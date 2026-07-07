import { Injectable } from '@nestjs/common';
import { Plan } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { UsageService } from '../../common/services/usage.service';

export interface PlanLimits {
  monthly_analyses: number | null; // null = unlimited
  people: number | null;
  memories: number | null;
  adjustments_per_session: number | null;
}

const PLAN_LIMITS: Record<Plan, PlanLimits> = {
  free: { monthly_analyses: 15, people: 3, memories: 25, adjustments_per_session: 3 },
  plus: { monthly_analyses: 300, people: 25, memories: 500, adjustments_per_session: 10 },
  pro: { monthly_analyses: null, people: null, memories: null, adjustments_per_session: null },
  team: { monthly_analyses: null, people: null, memories: null, adjustments_per_session: null },
};

@Injectable()
export class BillingService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly usage: UsageService,
  ) {}

  async getCurrentPlan(userId: string): Promise<Plan> {
    const sub = await this.prisma.subscription.findFirst({
      where: { userId, status: { in: ['active', 'trialing'] } },
      orderBy: { createdAt: 'desc' },
    });
    return sub?.plan ?? 'free';
  }

  async getPlan(userId: string) {
    const sub = await this.prisma.subscription.findFirst({
      where: { userId, status: { in: ['active', 'trialing'] } },
      orderBy: { createdAt: 'desc' },
    });
    const plan = sub?.plan ?? 'free';
    return {
      plan,
      status: sub?.status ?? 'active',
      provider: sub?.provider ?? null,
      current_period_end: sub?.currentPeriodEnd ?? null,
      cancel_at_period_end: sub?.cancelAtPeriodEnd ?? false,
      limits: PLAN_LIMITS[plan],
    };
  }

  async getEntitlements(userId: string) {
    const plan = await this.getCurrentPlan(userId);
    const limits = PLAN_LIMITS[plan];

    const [analysesUsed, peopleCount, memoriesCount] = await Promise.all([
      this.usage.countMonthlyAnalyses(userId),
      this.prisma.person.count({ where: { userId, isArchived: false } }),
      this.prisma.memory.count({ where: { userId, status: 'active' } }),
    ]);

    const remaining = (limit: number | null, used: number): number | null =>
      limit === null ? null : Math.max(0, limit - used);

    return {
      plan,
      limits,
      usage: {
        monthly_analyses: analysesUsed,
        people: peopleCount,
        memories: memoriesCount,
      },
      remaining: {
        monthly_analyses: remaining(limits.monthly_analyses, analysesUsed),
        people: remaining(limits.people, peopleCount),
        memories: remaining(limits.memories, memoriesCount),
      },
      can_analyze:
        limits.monthly_analyses === null || analysesUsed < limits.monthly_analyses,
    };
  }

  async checkout(userId: string, plan: Plan) {
    // Stub: a real implementation would create a Stripe Checkout Session.
    const url = `https://checkout.example.test/session/${userId}?plan=${plan}`;
    return { checkout_url: url, plan };
  }

  async portal(userId: string) {
    // Stub: a real implementation would create a Stripe Billing Portal session.
    return { portal_url: `https://billing.example.test/portal/${userId}` };
  }
}
