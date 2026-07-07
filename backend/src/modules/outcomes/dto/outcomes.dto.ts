import {
  IsBoolean,
  IsEnum,
  IsInt,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import { Goal, OutcomeStatus } from '@prisma/client';

export class UpsertOutcomeDto {
  @IsEnum(OutcomeStatus)
  outcome_status!: OutcomeStatus;

  @IsOptional()
  @IsEnum(Goal)
  selected_goal?: Goal;

  @IsOptional()
  @IsBoolean()
  goal_achieved?: boolean;

  @IsOptional()
  @IsBoolean()
  used_suggested_reply?: boolean;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(5)
  relationship_impact?: number;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  note?: string;
}
