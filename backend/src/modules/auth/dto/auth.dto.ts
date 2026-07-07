import { IsEmail, IsString, MinLength } from 'class-validator';

export class MagicLinkDto {
  @IsEmail()
  email!: string;
}

export class VerifyDto {
  @IsEmail()
  email!: string;

  @IsString()
  @MinLength(6)
  magic_token!: string;
}

export class RefreshDto {
  @IsString()
  refresh_token!: string;
}
