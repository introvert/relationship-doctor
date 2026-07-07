import {
  IsEnum,
  IsInt,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import { FeedbackCategory } from '@prisma/client';

export class SelectedDto {
  @IsOptional()
  @IsString()
  @MaxLength(20000)
  user_edited_output?: string;
}

export class FeedbackDto {
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(5)
  rating?: number;

  @IsOptional()
  @IsEnum(FeedbackCategory)
  feedback_category?: FeedbackCategory;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  note?: string;
}
