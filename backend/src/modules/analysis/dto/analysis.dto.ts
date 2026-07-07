import { IsBoolean, IsEnum, IsIn, IsOptional, IsUUID } from 'class-validator';
import { Goal } from '@prisma/client';

export class AnalyzeDto {
  @IsOptional()
  @IsBoolean()
  force_goal_selector?: boolean;

  @IsOptional()
  @IsEnum(Goal)
  selected_goal?: Goal;
}

export const ADJUSTMENT_TYPES = [
  'de_escalate',
  'hold_boundary',
  'take_accountability',
  'make_warmer',
  'make_shorter',
  'make_professional',
  'make_affectionate',
  'make_more_direct',
  'stop_over_explaining',
  'say_no_clearly',
] as const;

export type AdjustmentType = (typeof ADJUSTMENT_TYPES)[number];

export class AdjustDto {
  @IsUUID()
  base_output_id!: string;

  @IsIn(ADJUSTMENT_TYPES as unknown as string[])
  adjustment_type!: AdjustmentType;
}
