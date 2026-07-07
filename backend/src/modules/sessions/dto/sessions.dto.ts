import {
  IsEnum,
  IsOptional,
  IsString,
  IsUUID,
  MaxLength,
} from 'class-validator';
import {
  Goal,
  SessionMemoryMode,
  SessionSource,
  SessionType,
} from '@prisma/client';
import { PaginationDto } from '../../../common/dto/pagination.dto';

export class CreateSessionDto {
  @IsEnum(SessionType)
  session_type!: SessionType;

  @IsOptional()
  @IsUUID()
  person_id?: string;

  @IsOptional()
  @IsEnum(SessionSource)
  source?: SessionSource;

  @IsOptional()
  @IsEnum(SessionMemoryMode)
  memory_mode?: SessionMemoryMode;

  @IsOptional()
  @IsString()
  @MaxLength(16)
  input_language?: string;

  @IsOptional()
  @IsString()
  @MaxLength(16)
  output_language?: string;
}

export class SetGoalDto {
  @IsEnum(Goal)
  selected_goal!: Goal;
}

export class ListSessionsDto extends PaginationDto {}
