import {
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import { randomInt } from 'crypto';
import { PrismaService } from '../../prisma/prisma.service';
import { JwtPayload } from './jwt.strategy';

@Injectable()
export class AuthService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly jwt: JwtService,
    private readonly config: ConfigService,
  ) {}

  /** Create user if missing, mint a short-lived magic token. Returns it (dev). */
  async requestMagicLink(email: string): Promise<{ magic_token: string; expires_at: Date }> {
    const normalizedEmail = email.trim().toLowerCase();
    // 6-digit dev-friendly code.
    const magicToken = String(randomInt(0, 1_000_000)).padStart(6, '0');
    const ttl = this.config.get<number>('magicLinkTtl') ?? 600;
    const expiresAt = new Date(Date.now() + ttl * 1000);

    await this.prisma.user.upsert({
      where: { email: normalizedEmail },
      update: { magicToken, magicTokenExpiresAt: expiresAt },
      create: { email: normalizedEmail, magicToken, magicTokenExpiresAt: expiresAt },
    });

    return { magic_token: magicToken, expires_at: expiresAt };
  }

  async verify(email: string, magicToken: string) {
    const normalizedEmail = email.trim().toLowerCase();
    const user = await this.prisma.user.findUnique({ where: { email: normalizedEmail } });

    if (
      !user ||
      !user.magicToken ||
      user.magicToken !== magicToken ||
      !user.magicTokenExpiresAt ||
      user.magicTokenExpiresAt.getTime() < Date.now()
    ) {
      throw new UnauthorizedException('Invalid or expired magic token');
    }

    const updated = await this.prisma.user.update({
      where: { id: user.id },
      data: {
        magicToken: null,
        magicTokenExpiresAt: null,
        emailVerifiedAt: user.emailVerifiedAt ?? new Date(),
        lastLoginAt: new Date(),
      },
    });

    const tokens = this.issueTokens(updated.id, updated.email);
    return {
      ...tokens,
      user: {
        id: updated.id,
        email: updated.email,
        display_name: updated.displayName,
      },
    };
  }

  async refresh(refreshToken: string): Promise<{ access_token: string }> {
    let payload: JwtPayload;
    try {
      payload = await this.jwt.verifyAsync<JwtPayload>(refreshToken, {
        secret: this.config.get<string>('jwt.refreshSecret'),
      });
    } catch {
      throw new UnauthorizedException('Invalid refresh token');
    }
    if (payload.type !== 'refresh') {
      throw new UnauthorizedException('Invalid token type');
    }
    const user = await this.prisma.user.findUnique({ where: { id: payload.sub } });
    if (!user) {
      throw new UnauthorizedException('User no longer exists');
    }
    const access_token = this.signAccess(user.id, user.email);
    return { access_token };
  }

  private issueTokens(userId: string, email: string) {
    return {
      access_token: this.signAccess(userId, email),
      refresh_token: this.signRefresh(userId, email),
    };
  }

  private signAccess(userId: string, email: string): string {
    const payload: JwtPayload = { sub: userId, email, type: 'access' };
    return this.jwt.sign(payload, {
      secret: this.config.get<string>('jwt.secret'),
      expiresIn: this.config.get<string>('jwt.accessTtl'),
    });
  }

  private signRefresh(userId: string, email: string): string {
    const payload: JwtPayload = { sub: userId, email, type: 'refresh' };
    return this.jwt.sign(payload, {
      secret: this.config.get<string>('jwt.refreshSecret'),
      expiresIn: this.config.get<string>('jwt.refreshTtl'),
    });
  }
}
