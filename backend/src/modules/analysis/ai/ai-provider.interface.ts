import {
  AdjustRequest,
  AiOutputContract,
  AiResult,
  AnalyzeRequest,
} from './ai-contract';

export const AI_PROVIDER = Symbol('AI_PROVIDER');

export interface AiProvider {
  readonly name: string;
  analyze(req: AnalyzeRequest): Promise<AiResult<AiOutputContract>>;
  adjust(req: AdjustRequest): Promise<AiResult<{ content: string; variants: { type: string; content: string }[] }>>;
}
