import { Injectable, NotFoundException } from '@nestjs/common';
import {
  Prisma,
  RelationshipCategory,
  RetentionPolicy,
  Session,
} from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { AuditService } from '../../common/services/audit.service';
import { computeExpiresAt, isExpired } from '../../common/utils/retention.util';
import { CreateSessionDto, SetGoalDto } from './dto/sessions.dto';
import { PaginationDto } from '../../common/dto/pagination.dto';

@Injectable()
export class SessionsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
  ) {}

  async create(userId: string, dto: CreateSessionDto) {
    // Default retention: text sessions keep for the session only.
    const retentionPolicy: RetentionPolicy = 'session_only';
    const now = new Date();

    const personSnapshot: {
      personDisplayNameSnapshot?: string;
      personRelationshipCategorySnapshot?: RelationshipCategory;
      personRelationshipSubtypeSnapshot?: string | null;
    } = {};
    let memoryMode = dto.memory_mode ?? 'ask_each_time';

    if (dto.person_id) {
      const person = await this.prisma.person.findFirst({
        where: { id: dto.person_id, userId },
      });
      if (!person) throw new NotFoundException('Person not found');
      personSnapshot.personDisplayNameSnapshot = person.displayName;
      personSnapshot.personRelationshipCategorySnapshot = person.relationshipCategory;
      personSnapshot.personRelationshipSubtypeSnapshot = person.relationshipSubtype;
      if (!dto.memory_mode && person.defaultMemoryMode) {
        memoryMode = person.defaultMemoryMode;
      }
    }

    const session = await this.prisma.session.create({
      data: {
        userId,
        personId: dto.person_id,
        source: dto.source,
        sessionType: dto.session_type,
        memoryMode,
        retentionPolicy,
        inputLanguage: dto.input_language ?? 'en',
        outputLanguage: dto.output_language ?? 'en',
        expiresAt: computeExpiresAt(retentionPolicy, now),
        ...personSnapshot,
      },
    });

    await this.audit.log({
      userId,
      action: 'session_created',
      targetType: 'session',
      targetId: session.id,
      metadata: { session_type: dto.session_type },
    });

    return this.serialize(session);
  }

  async list(userId: string, pagination: PaginationDto) {
    const where: Prisma.SessionWhereInput = {
      userId,
      status: { not: 'deleted' },
    };
    const [total, sessions] = await this.prisma.$transaction([
      this.prisma.session.count({ where }),
      this.prisma.session.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip: pagination.skip,
        take: pagination.limit,
      }),
    ]);
    return {
      data: sessions.map((s) => this.serialize(s)),
      meta: {
        page: pagination.page,
        limit: pagination.limit,
        total,
        total_pages: Math.ceil(total / pagination.limit),
      },
    };
  }

  async get(userId: string, id: string) {
    const session = await this.findOwned(userId, id);

    const [latestOutput, inputs] = await Promise.all([
      this.prisma.sessionOutput.findFirst({
        where: { sessionId: id },
        orderBy: { createdAt: 'desc' },
      }),
      this.prisma.sessionInput.findMany({
        where: { sessionId: id },
        orderBy: { createdAt: 'asc' },
      }),
    ]);

    const now = new Date();

    return {
      ...this.serialize(session),
      inputs: inputs.map((i) => {
        const expired = isExpired(i.expiresAt, now) || !!i.purgedAt;
        return {
          id: i.id,
          input_type: i.inputType,
          retention_policy: i.retentionPolicy,
          ocr_status: i.ocrStatus,
          char_count: i.charCount,
          language: i.language,
          input_hash: i.inputHash,
          content_fingerprint: i.contentFingerprint,
          // Never surface raw content that has expired or been purged.
          content_available: !expired,
          expires_at: i.expiresAt,
          purged_at: i.purgedAt,
          created_at: i.createdAt,
        };
      }),
      latest_output: latestOutput ? this.serializeOutputSummary(latestOutput) : null,
    };
  }

  async setGoal(userId: string, id: string, dto: SetGoalDto) {
    await this.findOwned(userId, id);
    const session = await this.prisma.session.update({
      where: { id },
      data: { selectedGoal: dto.selected_goal },
    });
    return this.serialize(session);
  }

  async complete(userId: string, id: string) {
    await this.findOwned(userId, id);
    const session = await this.prisma.session.update({
      where: { id },
      data: { status: 'completed', completedAt: new Date() },
    });
    await this.audit.log({
      userId,
      action: 'session_completed',
      targetType: 'session',
      targetId: id,
    });
    return this.serialize(session);
  }

  async remove(userId: string, id: string) {
    await this.findOwned(userId, id);
    await this.prisma.session.update({
      where: { id },
      data: { status: 'deleted', deletedAt: new Date() },
    });
    await this.audit.log({
      userId,
      action: 'session_deleted',
      targetType: 'session',
      targetId: id,
    });
    return { id, deleted: true };
  }

  /** Shared ownership+existence check used across modules. */
  async findOwned(userId: string, id: string): Promise<Session> {
    const session = await this.prisma.session.findFirst({
      where: { id, userId, status: { not: 'deleted' } },
    });
    if (!session) throw new NotFoundException('Session not found');
    return session;
  }

  private serialize(s: Session) {
    return {
      id: s.id,
      person_id: s.personId,
      source: s.source,
      session_type: s.sessionType,
      status: s.status,
      selected_goal: s.selectedGoal,
      stakes_level: s.stakesLevel,
      memory_mode: s.memoryMode,
      retention_policy: s.retentionPolicy,
      input_language: s.inputLanguage,
      output_language: s.outputLanguage,
      person_snapshot: s.personDisplayNameSnapshot
        ? {
            display_name: s.personDisplayNameSnapshot,
            relationship_category: s.personRelationshipCategorySnapshot,
            relationship_subtype: s.personRelationshipSubtypeSnapshot,
          }
        : null,
      completed_at: s.completedAt,
      expires_at: s.expiresAt,
      created_at: s.createdAt,
      updated_at: s.updatedAt,
    };
  }

  private serializeOutputSummary(o: {
    id: string;
    outputType: string;
    recommendedNextMove: string | null;
    shouldNotSend: boolean;
    qualityStatus: string;
    createdAt: Date;
  }) {
    return {
      id: o.id,
      output_type: o.outputType,
      recommended_next_move: o.recommendedNextMove,
      should_not_send: o.shouldNotSend,
      quality_status: o.qualityStatus,
      created_at: o.createdAt,
    };
  }
}
