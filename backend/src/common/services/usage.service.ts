import { Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';

export interface UsageInput {
  userId: string;
  eventType: string;
  sessionId?: string | null;
  outputId?: string | null;
  /** MUST contain no raw content — counts / enums / ids only. */
  metadata?: Prisma.InputJsonValue;
}

@Injectable()
export class UsageService {
  constructor(private readonly prisma: PrismaService) {}

  async emit(input: UsageInput): Promise<void> {
    await this.prisma.usageEvent.create({
      data: {
        userId: input.userId,
        eventType: input.eventType,
        sessionId: input.sessionId ?? undefined,
        outputId: input.outputId ?? undefined,
        eventMetadata: input.metadata,
      },
    });
  }

  /** Count analysis events in the current calendar month for entitlement checks. */
  async countMonthlyAnalyses(userId: string): Promise<number> {
    const start = new Date();
    start.setUTCDate(1);
    start.setUTCHours(0, 0, 0, 0);
    return this.prisma.usageEvent.count({
      where: {
        userId,
        eventType: 'analysis_requested',
        createdAt: { gte: start },
      },
    });
  }
}
