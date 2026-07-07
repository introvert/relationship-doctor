import {
  IsEnum,
  IsOptional,
  IsString,
  IsUUID,
  MaxLength,
} from 'class-validator';
import { MemoryStatus, MemoryType, Sensitivity } from '@prisma/client';

export class UpdateMemoryDto {
  @IsOptional()
  @IsString()
  @MaxLength(4000)
  content?: string;

  @IsOptional()
  @IsEnum(MemoryType)
  memory_type?: MemoryType;

  @IsOptional()
  @IsEnum(Sensitivity)
  sensitivity?: Sensitivity;

  @IsOptional()
  @IsEnum(MemoryStatus)
  status?: MemoryStatus;
}

export class ApproveSuggestionDto {
  @IsOptional()
  @IsString()
  @MaxLength(4000)
  content?: string;

  @IsOptional()
  @IsEnum(MemoryType)
  memory_type?: MemoryType;

  @IsOptional()
  @IsEnum(Sensitivity)
  sensitivity?: Sensitivity;

  @IsOptional()
  @IsUUID()
  person_id?: string;
}
