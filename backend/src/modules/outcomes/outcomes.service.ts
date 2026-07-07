import { Injectable, NotFoundException } from '@nestjs/common';
import { Outcome } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { UsageService } from '../../common/services/usage.service';
import { SessionsService } from '../sessions/sessions.service';
import { UpsertOutcomeDto } from './dto/outcomes.dto';

@Injectable()
export class OutcomesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly usage: UsageService,
    private readonly sessions: SessionsService,
  ) {}

  async upsert(userId: string, sessionId: string, dto: UpsertOutcomeDto) {
    const session = await this.sessions.findOwned(userId, sessionId);

    const outcome = await this.prisma.outcome.upsert({
      where: { sessionId },
      update: {
        outcomeStatus: dto.outcome_status,
        selectedGoal: dto.selected_goal ?? session.selectedGoal,
        goalAchieved: dto.goal_achieved,
        usedSuggestedReply: dto.used_suggested_reply,
        relationshipImpact: dto.relationship_impact,
        note: dto.note,
      },
      create: {
        sessionId,
        userId,
        outcomeStatus: dto.outcome_status,
        selectedGoal: dto.selected_goal ?? session.selectedGoal,
        goalAchieved: dto.goal_achieved,
        usedSuggestedReply: dto.used_suggested_reply,
        relationshipImpact: dto.relationship_impact,
        note: dto.note,
      },
    });

    await this.usage.emit({
      userId,
      eventType: 'outcome_recorded',
      sessionId,
      metadata: {
        outcome_status: dto.outcome_status,
        goal_achieved: dto.goal_achieved ?? null,
        relationship_impact: dto.relationship_impact ?? null,
      },
    });

    return this.serialize(outcome);
  }

  async get(userId: string, sessionId: string) {
    await this.sessions.findOwned(userId, sessionId);
    const outcome = await this.prisma.outcome.findUnique({ where: { sessionId } });
    if (!outcome) throw new NotFoundException('Outcome not recorded yet');
    return this.serialize(outcome);
  }

  private serialize(o: Outcome) {
    return {
      id: o.id,
      session_id: o.sessionId,
      outcome_status: o.outcomeStatus,
      selected_goal: o.selectedGoal,
      goal_achieved: o.goalAchieved,
      used_suggested_reply: o.usedSuggestedReply,
      relationship_impact: o.relationshipImpact,
      note: o.note,
      created_at: o.createdAt,
      updated_at: o.updatedAt,
    };
  }
}
