import { IsEnum, IsOptional, IsString, MaxLength } from 'class-validator';
import { RetentionPolicy } from '@prisma/client';

export class CreateTextInputDto {
  @IsString()
  @MaxLength(20000)
  raw_text!: string;

  @IsOptional()
  @IsEnum(RetentionPolicy)
  retention_policy?: RetentionPolicy;

  @IsOptional()
  @IsString()
  @MaxLength(4000)
  typed_context?: string;
}

export class CreateScreenshotInputDto {
  @IsOptional()
  @IsEnum(RetentionPolicy)
  retention_policy?: RetentionPolicy;
}
