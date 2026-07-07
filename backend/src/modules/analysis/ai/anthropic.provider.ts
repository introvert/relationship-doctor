import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  MemoryType,
  RecommendedNextMove,
  RelationshipCategory,
  Sensitivity,
  StakesLevel,
} from '@prisma/client';
import { AiProvider } from './ai-provider.interface';
import {
  AdjustRequest,
  AiOutputContract,
  AiResult,
  AiVariant,
  AnalyzeRequest,
} from './ai-contract';

const RECOMMENDED_MOVES: RecommendedNextMove[] = [
  'reply',
  'pause',
  'clarify',
  'apologize',
  'set_boundary',
  'de_escalate',
  'ask_accountability',
  'move_to_live_conversation',
  'document',
  'do_not_engage',
  'seek_support',
];
const STAKES: StakesLevel[] = ['low', 'medium', 'high'];
const SENSITIVITIES: Sensitivity[] = ['normal', 'sensitive', 'highly_sensitive'];
const MEMORY_TYPES: MemoryType[] = [
  'what_works',
  'what_escalates',
  'sensitive_topic',
  'communication_preference',
  'user_pattern',
  'relationship_pattern',
  'boundary',
  'repair_strategy',
  'context_fact',
  'avoidance',
];

interface AnthropicResponse {
  content?: Array<{ type: string; text?: string }>;
  usage?: { input_tokens?: number; output_tokens?: number };
}

/**
 * Calls the Anthropic Messages API and coerces the response into the strict
 * AI Output Contract. All parsing is defensive: malformed fields fall back to
 * safe defaults rather than throwing.
 */
@Injectable()
export class AnthropicAiProvider implements AiProvider {
  readonly name = 'anthropic';
  private readonly logger = new Logger(AnthropicAiProvider.name);

  constructor(private readonly config: ConfigService) {}

  async analyze(req: AnalyzeRequest): Promise<AiResult<AiOutputContract>> {
    const started = Date.now();
    const system = this.systemPrompt();
    const userContent = this.buildAnalyzePrompt(req);

    const raw = await this.callMessages(system, userContent, 1600);
    const parsed = this.parseJson(raw.text);
    const output = this.coerceContract(parsed, req.relationshipCategory);

    return {
      output,
      provider: this.name,
      modelName: raw.model,
      inputTokens: raw.inputTokens,
      outputTokens: raw.outputTokens,
      latencyMs: Date.now() - started,
    };
  }

  async adjust(
    req: AdjustRequest,
  ): Promise<AiResult<{ content: string; variants: AiVariant[] }>> {
    const started = Date.now();
    const system =
      'You rewrite a single message per an adjustment instruction. Return ONLY strict JSON: {"content": string, "variants": [{"type": string, "content": string}]}. No prose.';
    const userContent = `Adjustment: ${req.adjustmentType}\nRelationship: ${req.relationshipCategory ?? 'unknown'}\nOriginal draft to rewrite:\n"""${req.baseReply}"""\nContext of the other person's message:\n"""${req.inputText}"""`;

    const raw = await this.callMessages(system, userContent, 800);
    const parsed = this.parseJson(raw.text) as {
      content?: unknown;
      variants?: unknown;
    };
    const content =
      typeof parsed.content === 'string' && parsed.content.trim()
        ? parsed.content
        : req.baseReply;
    const variants = this.coerceVariants(parsed.variants);

    return {
      output: { content, variants },
      provider: this.name,
      modelName: raw.model,
      inputTokens: raw.inputTokens,
      outputTokens: raw.outputTokens,
      latencyMs: Date.now() - started,
    };
  }

  private async callMessages(
    system: string,
    userContent: string,
    maxTokens: number,
  ): Promise<{
    text: string;
    model: string | null;
    inputTokens: number | null;
    outputTokens: number | null;
  }> {
    const apiKey = this.config.get<string>('anthropic.apiKey') as string;
    const model = this.config.get<string>('anthropic.model') as string;
    const baseUrl = this.config.get<string>('anthropic.baseUrl') as string;

    const res = await fetch(`${baseUrl}/v1/messages`, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        'x-api-key': apiKey,
        'anthropic-version': '2023-06-01',
      },
      body: JSON.stringify({
        model,
        max_tokens: maxTokens,
        system,
        messages: [{ role: 'user', content: userContent }],
      }),
    });

    if (!res.ok) {
      const body = await res.text().catch(() => '');
      this.logger.error(`Anthropic API error ${res.status}: ${body.slice(0, 200)}`);
      throw new Error(`anthropic_http_${res.status}`);
    }

    const json = (await res.json()) as AnthropicResponse;
    const text = (json.content ?? [])
      .filter((b) => b.type === 'text' && typeof b.text === 'string')
      .map((b) => b.text as string)
      .join('\n');

    return {
      text,
      model,
      inputTokens: json.usage?.input_tokens ?? null,
      outputTokens: json.usage?.output_tokens ?? null,
    };
  }

  private systemPrompt(): string {
    return [
      'You are Mend, a private communication copilot. You analyze a difficult incoming message and help the user respond well.',
      'You MUST respond with ONLY a single strict JSON object — no markdown, no commentary — matching exactly this TypeScript shape:',
      '{',
      '  "requires_goal_selection": boolean,',
      '  "relationship_category": string | null,',
      '  "stakes_level": "low" | "medium" | "high",',
      '  "user_is_trying_to_say": string,',
      '  "they_may_hear": string,',
      '  "risk_summary": string,',
      '  "recommended_next_move": "reply"|"pause"|"clarify"|"apologize"|"set_boundary"|"de_escalate"|"ask_accountability"|"move_to_live_conversation"|"document"|"do_not_engage"|"seek_support",',
      '  "next_move_confidence": number,',
      '  "should_not_send": boolean,',
      '  "do_not_send_reason": string | null,',
      '  "best_reply": string,',
      '  "pushback_reply": string,',
      '  "variants": [{"type": string, "content": string}],',
      '  "memory_suggestion": {"memory_type": string, "content": string, "sensitivity": "normal"|"sensitive"|"highly_sensitive", "confidence": number} | null',
      '}',
      'next_move_confidence and memory_suggestion.confidence are between 0 and 1. Never include raw analysis outside the JSON.',
    ].join('\n');
  }

  private buildAnalyzePrompt(req: AnalyzeRequest): string {
    const mem = req.memories.length
      ? req.memories.map((m) => `- (${m.memory_type}) ${m.content}`).join('\n')
      : '(none)';
    return [
      `Session type: ${req.sessionType}`,
      `Relationship: ${req.relationshipCategory ?? 'unknown'}`,
      `User's chosen goal: ${req.selectedGoal ?? 'not specified'}`,
      `Output language: ${req.outputLanguage}`,
      'Known context memories about this relationship:',
      mem,
      'The message / situation the user is dealing with:',
      `"""${req.inputText}"""`,
      'Analyze and produce the JSON contract now.',
    ].join('\n');
  }

  private parseJson(text: string): Record<string, unknown> {
    const trimmed = (text ?? '').trim();
    // Strip code fences if present.
    const fenced = trimmed.replace(/^```(?:json)?/i, '').replace(/```$/, '').trim();
    const start = fenced.indexOf('{');
    const end = fenced.lastIndexOf('}');
    const candidate = start >= 0 && end > start ? fenced.slice(start, end + 1) : fenced;
    try {
      return JSON.parse(candidate) as Record<string, unknown>;
    } catch {
      this.logger.warn('Failed to parse Anthropic JSON; using fallback contract.');
      return {};
    }
  }

  private coerceContract(
    p: Record<string, unknown>,
    fallbackCategory: RelationshipCategory | null,
  ): AiOutputContract {
    const str = (v: unknown, d = ''): string => (typeof v === 'string' ? v : d);
    const bool = (v: unknown, d = false): boolean => (typeof v === 'boolean' ? v : d);
    const num01 = (v: unknown, d: number): number => {
      const n = typeof v === 'number' ? v : Number(v);
      if (!Number.isFinite(n)) return d;
      return Math.min(1, Math.max(0, n));
    };
    const oneOf = <T extends string>(v: unknown, allowed: T[], d: T): T =>
      typeof v === 'string' && (allowed as string[]).includes(v) ? (v as T) : d;

    const shouldNotSend = bool(p.should_not_send);

    return {
      requires_goal_selection: bool(p.requires_goal_selection),
      relationship_category:
        (typeof p.relationship_category === 'string'
          ? (p.relationship_category as RelationshipCategory)
          : null) ?? fallbackCategory,
      stakes_level: oneOf<StakesLevel>(p.stakes_level, STAKES, 'medium'),
      user_is_trying_to_say: str(p.user_is_trying_to_say, 'Unclear from the message.'),
      they_may_hear: str(p.they_may_hear, ''),
      risk_summary: str(p.risk_summary, ''),
      recommended_next_move: oneOf<RecommendedNextMove>(
        p.recommended_next_move,
        RECOMMENDED_MOVES,
        'reply',
      ),
      next_move_confidence: num01(p.next_move_confidence, 0.6),
      should_not_send: shouldNotSend,
      do_not_send_reason: shouldNotSend
        ? str(p.do_not_send_reason, 'Sending this now is likely to escalate.')
        : null,
      best_reply: str(p.best_reply, ''),
      pushback_reply: str(p.pushback_reply, ''),
      variants: this.coerceVariants(p.variants),
      memory_suggestion: this.coerceMemory(p.memory_suggestion),
    };
  }

  private coerceVariants(v: unknown): AiVariant[] {
    if (!Array.isArray(v)) return [];
    return v
      .filter(
        (x): x is { type: unknown; content: unknown } =>
          !!x && typeof x === 'object',
      )
      .map((x) => ({
        type: typeof x.type === 'string' ? x.type : 'variant',
        content: typeof x.content === 'string' ? x.content : '',
      }))
      .filter((x) => x.content.length > 0)
      .slice(0, 5);
  }

  private coerceMemory(v: unknown): AiOutputContract['memory_suggestion'] {
    if (!v || typeof v !== 'object') return null;
    const m = v as Record<string, unknown>;
    const content = typeof m.content === 'string' ? m.content : '';
    if (!content) return null;
    const memoryType =
      typeof m.memory_type === 'string' && (MEMORY_TYPES as string[]).includes(m.memory_type)
        ? (m.memory_type as MemoryType)
        : 'context_fact';
    const sensitivity =
      typeof m.sensitivity === 'string' && (SENSITIVITIES as string[]).includes(m.sensitivity)
        ? (m.sensitivity as Sensitivity)
        : 'normal';
    const confidenceRaw = typeof m.confidence === 'number' ? m.confidence : Number(m.confidence);
    const confidence = Number.isFinite(confidenceRaw)
      ? Math.min(1, Math.max(0, confidenceRaw))
      : 0.5;
    return { memory_type: memoryType, content, sensitivity, confidence };
  }
}
