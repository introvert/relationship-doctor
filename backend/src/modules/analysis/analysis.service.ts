import {
  BadRequestException,
  Inject,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  AiPurpose,
  AiStatus,
  Prisma,
  RetentionPolicy,
  SessionOutput,
} from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { UsageService } from '../../common/services/usage.service';
import { computeExpiresAt, isExpired } from '../../common/utils/retention.util';
import { AI_PROVIDER, AiProvider } from './ai/ai-provider.interface';
import {
  AiMemoryContext,
  AiOutputContract,
  GOAL_OPTIONS,
} from './ai/ai-contract';
import { AdjustDto, AnalyzeDto } from './dto/analysis.dto';
import { SessionsService } from '../sessions/sessions.service';

const PROMPT_VERSION = 'analyze@1';

@Injectable()
export class AnalysisService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly usage: UsageService,
    private readonly sessions: SessionsService,
    @Inject(AI_PROVIDER) private readonly ai: AiProvider,
  ) {}

  async analyze(userId: string, sessionId: string, dto: AnalyzeDto) {
    const session = await this.sessions.findOwned(userId, sessionId);

    // Persist goal if provided inline.
    const selectedGoal = dto.selected_goal ?? session.selectedGoal;
    if (dto.selected_goal && dto.selected_goal !== session.selectedGoal) {
      await this.prisma.session.update({
        where: { id: sessionId },
        data: { selectedGoal: dto.selected_goal },
      });
    }

    // Gather + normalize the freshest usable input content (respect retention).
    const inputText = await this.collectInputText(sessionId);
    if (!inputText) {
      throw new BadRequestException(
        'No analyzable input on this session. Add text or a screenshot first.',
      );
    }

    await this.usage.emit({
      userId,
      eventType: 'analysis_requested',
      sessionId,
      metadata: { session_type: session.sessionType, char_count: inputText.length },
    });

    // Goal-ambiguity gate: if no goal AND (forced OR heuristic ambiguous) -> ask.
    const ambiguous = this.isGoalAmbiguous(inputText);
    if (!selectedGoal && (dto.force_goal_selector || ambiguous)) {
      return {
        session_id: sessionId,
        output_id: null,
        requires_goal_selection: true,
        goal_options: GOAL_OPTIONS,
        output: null,
        memory_suggestion: null,
      };
    }

    // Retrieve approved memories the session is allowed to use.
    const memories = await this.retrieveMemories(userId, session.personId, session.memoryMode);

    // Call the AI provider (real or mock).
    let contract: AiOutputContract;
    let providerName = this.ai.name;
    let modelName: string | null = null;
    let inputTokens: number | null = null;
    let outputTokens: number | null = null;
    let latencyMs = 0;
    let aiStatus: AiStatus = 'success';

    try {
      const result = await this.ai.analyze({
        sessionType: session.sessionType,
        relationshipCategory: session.personRelationshipCategorySnapshot,
        selectedGoal: selectedGoal ?? null,
        inputText,
        memories: memories.map<AiMemoryContext>((m) => ({
          id: m.id,
          memory_type: m.memoryType,
          content: m.content,
          sensitivity: m.sensitivity,
        })),
        inputLanguage: session.inputLanguage,
        outputLanguage: session.outputLanguage,
      });
      contract = result.output;
      providerName = result.provider;
      modelName = result.modelName;
      inputTokens = result.inputTokens;
      outputTokens = result.outputTokens;
      latencyMs = result.latencyMs;
    } catch (err) {
      aiStatus = 'failed';
      await this.logAiRun(userId, sessionId, null, 'analyze_session', providerName, null, aiStatus, {
        latencyMs,
        errorCode: err instanceof Error ? err.message.slice(0, 120) : 'unknown',
      });
      throw new BadRequestException('AI analysis failed. Please retry.');
    }

    const retentionPolicy: RetentionPolicy = session.retentionPolicy;

    // Persist everything atomically.
    const { output, suggestion } = await this.prisma.$transaction(async (tx) => {
      const created = await tx.sessionOutput.create({
        data: {
          sessionId,
          userId,
          outputType: 'main',
          retentionPolicy,
          qualityStatus: contract.next_move_confidence < 0.4 ? 'low_confidence' : 'normal',
          hereIsTheRead: contract.user_is_trying_to_say,
          theyMayHear: contract.they_may_hear,
          riskSummary: contract.risk_summary,
          recommendedNextMove: contract.recommended_next_move,
          nextMoveConfidence: new Prisma.Decimal(contract.next_move_confidence),
          stakesLevel: contract.stakes_level,
          shouldNotSend: contract.should_not_send,
          doNotSendReason: contract.do_not_send_reason,
          bestReply: contract.best_reply,
          pushbackReply: contract.pushback_reply,
          variants: contract.variants as unknown as Prisma.InputJsonValue,
          structuredPayload: contract as unknown as Prisma.InputJsonValue,
          modelName,
          promptVersion: PROMPT_VERSION,
          expiresAt: computeExpiresAt(retentionPolicy),
        },
      });

      // Persist which memories informed this output.
      if (memories.length) {
        await tx.outputMemoryRef.createMany({
          data: memories.map((m) => ({
            outputId: created.id,
            memoryId: m.id,
            userId,
          })),
          skipDuplicates: true,
        });
        await tx.memory.updateMany({
          where: { id: { in: memories.map((m) => m.id) } },
          data: { usageCount: { increment: 1 }, lastUsedAt: new Date() },
        });
      }

      // Stakes snapshot back onto the session.
      await tx.session.update({
        where: { id: sessionId },
        data: { stakesLevel: contract.stakes_level },
      });

      // Create a pending memory suggestion (NEVER a memory row here).
      let createdSuggestion = null;
      if (contract.memory_suggestion) {
        createdSuggestion = await tx.memorySuggestion.create({
          data: {
            userId,
            sessionId,
            personId: session.personId,
            memoryType: contract.memory_suggestion.memory_type,
            content: contract.memory_suggestion.content,
            sensitivity: contract.memory_suggestion.sensitivity,
            confidence: new Prisma.Decimal(contract.memory_suggestion.confidence),
            status: 'pending',
          },
        });
      }

      return { output: created, suggestion: createdSuggestion };
    });

    // Log ai_run (no raw prompt/content stored).
    await this.logAiRun(
      userId,
      sessionId,
      output.id,
      'analyze_session',
      providerName,
      modelName,
      aiStatus,
      { latencyMs, inputTokens, outputTokens },
    );

    // Usage events (no raw content).
    await this.usage.emit({
      userId,
      eventType: 'output_generated',
      sessionId,
      outputId: output.id,
      metadata: {
        provider: providerName,
        recommended_next_move: contract.recommended_next_move,
        stakes_level: contract.stakes_level,
        memories_used: memories.length,
      },
    });
    if (contract.should_not_send) {
      await this.usage.emit({
        userId,
        eventType: 'do_not_send_shown',
        sessionId,
        outputId: output.id,
        metadata: { stakes_level: contract.stakes_level },
      });
    }

    return this.renderAnalyzeResponse(sessionId, output, contract, suggestion);
  }

  async adjust(userId: string, sessionId: string, dto: AdjustDto) {
    const session = await this.sessions.findOwned(userId, sessionId);
    const base = await this.prisma.sessionOutput.findFirst({
      where: { id: dto.base_output_id, userId, sessionId },
    });
    if (!base) throw new NotFoundException('Base output not found');

    const inputText = await this.collectInputText(sessionId);

    let content: string;
    let variants: { type: string; content: string }[];
    let providerName = this.ai.name;
    let modelName: string | null = null;
    let latencyMs = 0;
    let aiStatus: AiStatus = 'success';

    try {
      const result = await this.ai.adjust({
        relationshipCategory: session.personRelationshipCategorySnapshot,
        adjustmentType: dto.adjustment_type,
        baseReply: base.bestReply ?? '',
        inputText: inputText ?? '',
      });
      content = result.output.content;
      variants = result.output.variants;
      providerName = result.provider;
      modelName = result.modelName;
      latencyMs = result.latencyMs;
    } catch (err) {
      aiStatus = 'failed';
      await this.logAiRun(
        userId,
        sessionId,
        base.id,
        'generate_adjustment',
        providerName,
        null,
        aiStatus,
        { latencyMs, errorCode: err instanceof Error ? err.message.slice(0, 120) : 'unknown' },
      );
      throw new BadRequestException('Adjustment failed. Please retry.');
    }

    const output = await this.prisma.sessionOutput.create({
      data: {
        sessionId,
        userId,
        outputType: 'adjustment',
        adjustmentType: dto.adjustment_type,
        baseOutputId: base.id,
        retentionPolicy: session.retentionPolicy,
        qualityStatus: 'normal',
        recommendedNextMove: base.recommendedNextMove,
        stakesLevel: base.stakesLevel,
        bestReply: content,
        pushbackReply: base.pushbackReply,
        variants: variants as unknown as Prisma.InputJsonValue,
        modelName,
        promptVersion: 'adjust@1',
        expiresAt: computeExpiresAt(session.retentionPolicy),
      },
    });

    await this.logAiRun(
      userId,
      sessionId,
      output.id,
      'generate_adjustment',
      providerName,
      modelName,
      aiStatus,
      { latencyMs },
    );
    await this.usage.emit({
      userId,
      eventType: 'adjustment_generated',
      sessionId,
      outputId: output.id,
      metadata: { adjustment_type: dto.adjustment_type },
    });

    return {
      session_id: sessionId,
      output_id: output.id,
      output_type: output.outputType,
      adjustment_type: output.adjustmentType,
      best_reply: output.bestReply,
      variants: output.variants,
    };
  }

  // ─────────────────────── helpers ───────────────────────

  private async collectInputText(sessionId: string): Promise<string | null> {
    const inputs = await this.prisma.sessionInput.findMany({
      where: { sessionId },
      orderBy: { createdAt: 'asc' },
    });
    const now = new Date();
    const parts: string[] = [];
    for (const i of inputs) {
      if (i.purgedAt || isExpired(i.expiresAt, now)) continue;
      if (i.rawText) parts.push(i.rawText);
      else if (i.ocrText) parts.push(i.ocrText);
      if (i.typedContext) parts.push(`[context] ${i.typedContext}`);
    }
    const joined = parts.join('\n').trim();
    return joined.length ? joined : null;
  }

  private isGoalAmbiguous(text: string): boolean {
    const lower = text.toLowerCase();
    // Short or emotionally-mixed inputs are ambiguous about intent.
    const conflicting =
      /(sorry|apolog)/.test(lower) && /(angry|mad|hurt|boundary|no\b|stop)/.test(lower);
    return text.trim().length < 40 || conflicting;
  }

  private async retrieveMemories(
    userId: string,
    personId: string | null,
    memoryMode: string,
  ) {
    if (!personId) return [];
    if (memoryMode === 'use_once_only') return [];

    // highly_sensitive only surfaced for save_to_person / save_privately modes.
    const allowHighlySensitive =
      memoryMode === 'save_to_person' || memoryMode === 'save_privately';

    return this.prisma.memory.findMany({
      where: {
        userId,
        personId,
        status: 'active',
        sensitivity: allowHighlySensitive
          ? undefined
          : { in: ['normal', 'sensitive'] },
      },
      orderBy: [{ usageCount: 'desc' }, { createdAt: 'desc' }],
      take: 10,
    });
  }

  private async logAiRun(
    userId: string,
    sessionId: string | null,
    outputId: string | null,
    purpose: AiPurpose,
    provider: string,
    modelName: string | null,
    status: AiStatus,
    extra: {
      latencyMs?: number;
      inputTokens?: number | null;
      outputTokens?: number | null;
      errorCode?: string;
    },
  ): Promise<void> {
    await this.prisma.aiRun.create({
      data: {
        userId,
        sessionId: sessionId ?? undefined,
        outputId: outputId ?? undefined,
        purpose,
        provider,
        modelName: modelName ?? undefined,
        status,
        promptVersion: PROMPT_VERSION,
        inputTokens: extra.inputTokens ?? undefined,
        outputTokens: extra.outputTokens ?? undefined,
        latencyMs: extra.latencyMs ?? undefined,
        errorCode: extra.errorCode ?? undefined,
      },
    });
  }

  private renderAnalyzeResponse(
    sessionId: string,
    output: SessionOutput,
    contract: AiOutputContract,
    suggestion: { id: string; content: string; memoryType: string } | null,
  ) {
    return {
      session_id: sessionId,
      output_id: output.id,
      requires_goal_selection: false,
      output: {
        here_is_the_read: contract.user_is_trying_to_say,
        they_may_hear: contract.they_may_hear,
        risk_summary: contract.risk_summary,
        recommended_next_move: contract.recommended_next_move,
        should_not_send: contract.should_not_send,
        do_not_send_reason: contract.do_not_send_reason,
        best_reply: contract.best_reply,
        pushback_reply: contract.pushback_reply,
        variants: contract.variants,
      },
      memory_suggestion: suggestion
        ? {
            id: suggestion.id,
            content: suggestion.content,
            memory_type: suggestion.memoryType,
          }
        : null,
    };
  }
}
