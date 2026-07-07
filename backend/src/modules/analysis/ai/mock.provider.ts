import { Injectable } from '@nestjs/common';
import {
  MemoryType,
  RecommendedNextMove,
  RelationshipCategory,
  StakesLevel,
} from '@prisma/client';
import { AiProvider } from './ai-provider.interface';
import {
  AdjustRequest,
  AiOutputContract,
  AiResult,
  AnalyzeRequest,
  AiVariant,
} from './ai-contract';

const ACCUSATORY = [
  'never',
  'always',
  'you clearly',
  'whatever',
  'you never',
  'you always',
  'shut up',
  'hate',
  'stupid',
  'idiot',
  'ridiculous',
  'damn',
  'hell',
];

/**
 * Deterministic, network-free heuristic provider. Fully functional fallback so
 * the app works without an ANTHROPIC_API_KEY.
 */
@Injectable()
export class MockAiProvider implements AiProvider {
  readonly name = 'mock';

  async analyze(req: AnalyzeRequest): Promise<AiResult<AiOutputContract>> {
    const started = Date.now();
    const text = req.inputText || '';
    const lower = text.toLowerCase();

    const hits = ACCUSATORY.filter((w) => lower.includes(w));
    const heated = hits.length > 0 || /[A-Z]{4,}/.test(text) || (text.match(/!/g)?.length ?? 0) >= 2;

    const stakes: StakesLevel = heated ? (hits.length >= 2 ? 'high' : 'medium') : 'low';
    const shouldNotSend = heated && hits.length >= 2;
    const recommended: RecommendedNextMove = shouldNotSend
      ? 'pause'
      : heated
        ? 'de_escalate'
        : 'reply';

    const tone = this.toneForRelationship(req.relationshipCategory);

    const theyMayHear = heated
      ? `They may hear this as an attack — the phrasing (${hits.slice(0, 3).join(', ') || 'the intensity'}) reads as blame, and they'll likely get defensive rather than hear the underlying need.`
      : `They may read this roughly as intended, though tone can flatten in text — they might hear it as slightly more transactional than you mean.`;

    const bestReply = this.softenedReply(text, tone, heated);
    const pushbackReply = this.pushbackReply(text, tone);

    const variants: AiVariant[] = [
      { type: 'warmer', content: this.warmer(bestReply, tone) },
      { type: 'shorter', content: this.shorter(bestReply) },
    ];

    const memoryHint = req.memories.length
      ? ` This aligns with what already works here: "${req.memories[0].content.slice(0, 80)}".`
      : '';

    const output: AiOutputContract = {
      requires_goal_selection: false,
      relationship_category: req.relationshipCategory,
      stakes_level: stakes,
      user_is_trying_to_say: this.summarizeIntent(text),
      they_may_hear: theyMayHear,
      risk_summary: heated
        ? 'High chance of escalation if sent as-is; the emotional charge outweighs the point you want to land.'
        : 'Low escalation risk. Main risk is tone flattening in text.',
      recommended_next_move: recommended,
      next_move_confidence: heated ? 0.82 : 0.66,
      should_not_send: shouldNotSend,
      do_not_send_reason: shouldNotSend
        ? 'This is likely to escalate. It reads as an attack and forecloses the outcome you actually want. Wait until the charge drops, then send the softened version.'
        : null,
      best_reply: bestReply,
      pushback_reply: pushbackReply,
      variants,
      memory_suggestion: {
        memory_type: this.memoryType(heated),
        content: heated
          ? `When tensions rise${req.relationshipCategory ? ` with this ${req.relationshipCategory.replace(/_/g, ' ')}` : ''}, direct accusations escalate quickly; naming the feeling instead lands better.${memoryHint}`
          : `A calm, specific ask tends to work well here.${memoryHint}`,
        sensitivity: 'normal',
        confidence: heated ? 0.7 : 0.55,
      },
    };

    return {
      output,
      provider: this.name,
      modelName: 'mock-heuristic-v1',
      inputTokens: Math.ceil(text.length / 4),
      outputTokens: Math.ceil(bestReply.length / 4),
      latencyMs: Date.now() - started,
    };
  }

  async adjust(
    req: AdjustRequest,
  ): Promise<AiResult<{ content: string; variants: AiVariant[] }>> {
    const started = Date.now();
    const tone = this.toneForRelationship(req.relationshipCategory);
    const content = this.applyAdjustment(req.adjustmentType, req.baseReply, tone);
    const variants: AiVariant[] = [
      { type: 'shorter', content: this.shorter(content) },
    ];
    return {
      output: { content, variants },
      provider: this.name,
      modelName: 'mock-heuristic-v1',
      inputTokens: Math.ceil(req.baseReply.length / 4),
      outputTokens: Math.ceil(content.length / 4),
      latencyMs: Date.now() - started,
    };
  }

  private toneForRelationship(cat: RelationshipCategory | null): string {
    switch (cat) {
      case 'romantic_partner':
        return 'warm and direct';
      case 'ex':
        return 'measured and boundaried';
      case 'boss':
      case 'client':
        return 'professional and concise';
      case 'employee':
        return 'clear and supportive';
      case 'parent_child':
      case 'family':
        return 'gentle and grounded';
      case 'cofounder':
        return 'candid and collaborative';
      case 'friend':
      case 'roommate':
        return 'easygoing and honest';
      default:
        return 'calm and respectful';
    }
  }

  private summarizeIntent(text: string): string {
    const snippet = text.replace(/\s+/g, ' ').trim().slice(0, 120);
    return snippet
      ? `You're trying to be heard about something that matters to you: "${snippet}${text.length > 120 ? '…' : ''}"`
      : `You're trying to open a conversation but haven't said much yet.`;
  }

  private softenedReply(text: string, tone: string, heated: boolean): string {
    if (heated) {
      return `Hey — I want to be honest that I'm frustrated, and I also don't want to make this worse. Can we talk about what happened? I'd rather understand each other than win the point.`;
    }
    const first = text.replace(/\s+/g, ' ').trim().split(/[.!?]/)[0] || 'this';
    return `Thanks for hearing me out. Here's where I'm at: ${first.toLowerCase()}. Can we find a time to sort it out together? (${tone})`;
  }

  private pushbackReply(_text: string, tone: string): string {
    return `I hear you, and I see it differently. I'm not okay with how that landed, and I'd like us to find a version that works for both of us. (${tone})`;
  }

  private warmer(reply: string, _tone: string): string {
    return `I care about us getting this right. ${reply}`;
  }

  private shorter(reply: string): string {
    const firstSentence = reply.split(/(?<=[.!?])\s/)[0] ?? reply;
    return firstSentence.replace(/\s*\([^)]*\)\s*$/, '').trim();
  }

  private applyAdjustment(type: string, base: string, tone: string): string {
    switch (type) {
      case 'de_escalate':
        return `Let's slow this down. ${this.shorter(base)} I'm not trying to fight — I want to understand.`;
      case 'hold_boundary':
        return `I want to be clear and kind at the same time: this doesn't work for me. ${this.shorter(base)}`;
      case 'take_accountability':
        return `You're right that I had a part in this. ${this.shorter(base)} I'm sorry, and I'll do better.`;
      case 'make_warmer':
        return this.warmer(base, tone);
      case 'make_shorter':
        return this.shorter(base);
      case 'make_professional':
        return `Thanks for the note. ${this.shorter(base)} Happy to discuss next steps.`;
      case 'make_affectionate':
        return `I love you and I'm on your side. ${this.shorter(base)}`;
      case 'make_more_direct':
        return `Here's the direct version: ${this.shorter(base)}`;
      case 'stop_over_explaining':
        return this.shorter(base);
      case 'say_no_clearly':
        return `No — I can't do that. ${this.shorter(base)}`;
      default:
        return base;
    }
  }

  private memoryType(heated: boolean): MemoryType {
    return heated ? 'what_escalates' : 'what_works';
  }
}
