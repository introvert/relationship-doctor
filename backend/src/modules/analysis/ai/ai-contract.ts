import {
  Goal,
  MemoryType,
  RecommendedNextMove,
  RelationshipCategory,
  Sensitivity,
  StakesLevel,
} from '@prisma/client';

export interface AiVariant {
  type: string; // e.g. 'warmer' | 'shorter' | ...
  content: string;
}

export interface AiMemorySuggestion {
  memory_type: MemoryType;
  content: string;
  sensitivity: Sensitivity;
  confidence: number; // 0..1
}

/** The strict AI Output Contract (spec section 14). */
export interface AiOutputContract {
  requires_goal_selection: boolean;
  relationship_category: RelationshipCategory | null;
  stakes_level: StakesLevel;
  user_is_trying_to_say: string;
  they_may_hear: string;
  risk_summary: string;
  recommended_next_move: RecommendedNextMove;
  next_move_confidence: number; // 0..1
  should_not_send: boolean;
  do_not_send_reason: string | null;
  best_reply: string;
  pushback_reply: string;
  variants: AiVariant[];
  memory_suggestion: AiMemorySuggestion | null;
}

export interface AiMemoryContext {
  id: string;
  memory_type: MemoryType;
  content: string;
  sensitivity: Sensitivity;
}

export interface AnalyzeRequest {
  sessionType: string;
  relationshipCategory: RelationshipCategory | null;
  selectedGoal: Goal | null;
  inputText: string;
  memories: AiMemoryContext[];
  inputLanguage: string;
  outputLanguage: string;
}

export interface AdjustRequest {
  relationshipCategory: RelationshipCategory | null;
  adjustmentType: string;
  baseReply: string;
  inputText: string;
}

export interface AiResult<T> {
  output: T;
  provider: string;
  modelName: string | null;
  inputTokens: number | null;
  outputTokens: number | null;
  latencyMs: number;
}

export const GOAL_OPTIONS: Goal[] = [
  'de_escalate',
  'get_clarity',
  'repair',
  'hold_boundary',
  'say_no',
  'take_accountability',
  'end_conversation',
];
