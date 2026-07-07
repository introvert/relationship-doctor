import {
  IsEnum,
  IsOptional,
  IsString,
  MaxLength,
} from 'class-validator';
import { RelationshipCategory, SessionMemoryMode } from '@prisma/client';

export class CreatePersonDto {
  @IsString()
  @MaxLength(120)
  display_name!: string;

  @IsEnum(RelationshipCategory)
  relationship_category!: RelationshipCategory;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  relationship_subtype?: string;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  pronouns?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  notes?: string;

  @IsOptional()
  @IsEnum(SessionMemoryMode)
  default_memory_mode?: SessionMemoryMode;
}

export class UpdatePersonDto {
  @IsOptional()
  @IsString()
  @MaxLength(120)
  display_name?: string;

  @IsOptional()
  @IsEnum(RelationshipCategory)
  relationship_category?: RelationshipCategory;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  relationship_subtype?: string;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  pronouns?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  notes?: string;

  @IsOptional()
  @IsEnum(SessionMemoryMode)
  default_memory_mode?: SessionMemoryMode;
}
