import { Body, Controller, HttpCode, Post } from '@nestjs/common';
import { Public } from '../../common/decorators/public.decorator';
import { AuthService } from './auth.service';
import { MagicLinkDto, RefreshDto, VerifyDto } from './dto/auth.dto';

@Controller('auth')
export class AuthController {
  constructor(private readonly auth: AuthService) {}

  @Public()
  @Post('magic-link')
  @HttpCode(200)
  async magicLink(@Body() dto: MagicLinkDto) {
    const result = await this.auth.requestMagicLink(dto.email);
    // In dev we return the token so the flow is testable end-to-end.
    return {
      email: dto.email.trim().toLowerCase(),
      magic_token: result.magic_token,
      expires_at: result.expires_at,
      message: 'Magic token issued (returned inline for dev testing).',
    };
  }

  @Public()
  @Post('verify')
  @HttpCode(200)
  async verify(@Body() dto: VerifyDto) {
    return this.auth.verify(dto.email, dto.magic_token);
  }

  @Public()
  @Post('refresh')
  @HttpCode(200)
  async refresh(@Body() dto: RefreshDto) {
    return this.auth.refresh(dto.refresh_token);
  }
}
