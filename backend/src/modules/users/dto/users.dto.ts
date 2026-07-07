import {
  IsBoolean,
  IsEnum,
  IsIn,
  IsOptional,
  IsString,
  MaxLength,
} from 'class-validator';
import { DefaultMemoryMode, SensitiveMemoryDefault } from '@prisma/client';

export class UpdateMeDto {
  @IsOptional()
  @IsString()
  @MaxLength(120)
  display_name?: string;

  @IsOptional()
  @IsString()
  @MaxLength(64)
  timezone?: string;
}

export class UpdateSettingsDto {
  @IsOptional()
  @IsEnum(DefaultMemoryMode)
  default_memory_mode?: DefaultMemoryMode;

  @IsOptional()
  @IsEnum(SensitiveMemoryDefault)
  sensitive_memory_default?: SensitiveMemoryDefault;

  @IsOptional()
  @IsString()
  @MaxLength(16)
  default_input_language?: string;

  @IsOptional()
  @IsString()
  @MaxLength(16)
  default_output_language?: string;

  @IsOptional()
  @IsString()
  @MaxLength(64)
  default_tone?: string;

  @IsOptional()
  @IsBoolean()
  telemetry_opt_in?: boolean;

  @IsOptional()
  @IsBoolean()
  auto_delete_screenshots?: boolean;
}

export class DeleteDataDto {
  @IsIn(['sessions', 'memories', 'people', 'all'])
  scope!: 'sessions' | 'memories' | 'people' | 'all';

  @IsBoolean()
  confirm!: boolean;
}
