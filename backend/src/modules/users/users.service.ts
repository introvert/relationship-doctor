import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { DataJobType, UserSettings } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { AuditService } from '../../common/services/audit.service';
import { DeleteDataDto, UpdateMeDto, UpdateSettingsDto } from './dto/users.dto';

@Injectable()
export class UsersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
  ) {}

  async getMe(userId: string) {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) throw new NotFoundException('User not found');
    return this.serializeUser(user);
  }

  async updateMe(userId: string, dto: UpdateMeDto) {
    const user = await this.prisma.user.update({
      where: { id: userId },
      data: {
        displayName: dto.display_name,
        timezone: dto.timezone,
      },
    });
    return this.serializeUser(user);
  }

  async getSettings(userId: string) {
    const settings = await this.ensureSettings(userId);
    return this.serializeSettings(settings);
  }

  async updateSettings(userId: string, dto: UpdateSettingsDto) {
    await this.ensureSettings(userId);
    const settings = await this.prisma.userSettings.update({
      where: { userId },
      data: {
        defaultMemoryMode: dto.default_memory_mode,
        sensitiveMemoryDefault: dto.sensitive_memory_default,
        defaultInputLanguage: dto.default_input_language,
        defaultOutputLanguage: dto.default_output_language,
        defaultTone: dto.default_tone,
        telemetryOptIn: dto.telemetry_opt_in,
        autoDeleteScreenshots: dto.auto_delete_screenshots,
      },
    });
    return this.serializeSettings(settings);
  }

  async ensureSettings(userId: string): Promise<UserSettings> {
    const existing = await this.prisma.userSettings.findUnique({ where: { userId } });
    if (existing) return existing;
    return this.prisma.userSettings.create({ data: { userId } });
  }

  async requestExport(userId: string) {
    const job = await this.prisma.dataJob.create({
      data: {
        userId,
        jobType: 'export',
        status: 'pending',
        params: { requested_at: new Date().toISOString() },
      },
    });
    await this.audit.log({
      userId,
      action: 'data_export_requested',
      targetType: 'data_job',
      targetId: job.id,
    });
    return { job_id: job.id, status: job.status };
  }

  async deleteData(userId: string, dto: DeleteDataDto) {
    if (!dto.confirm) {
      throw new BadRequestException('Deletion must be confirmed (confirm: true)');
    }

    const jobType = this.scopeToJobType(dto.scope);
    const job = await this.prisma.dataJob.create({
      data: {
        userId,
        jobType,
        status: 'processing',
        params: { scope: dto.scope },
        startedAt: new Date(),
      },
    });

    const now = new Date();
    const counts: Record<string, number> = {};

    await this.prisma.$transaction(async (tx) => {
      if (dto.scope === 'sessions' || dto.scope === 'all' || dto.scope === 'people') {
        const res = await tx.session.updateMany({
          where: { userId, deletedAt: null },
          data: { status: 'deleted', deletedAt: now },
        });
        counts.sessions = res.count;
      }
      if (dto.scope === 'memories' || dto.scope === 'all') {
        const res = await tx.memory.updateMany({
          where: { userId, status: { not: 'deleted' } },
          data: { status: 'deleted' },
        });
        counts.memories = res.count;
      }
      if (dto.scope === 'people' || dto.scope === 'all') {
        const res = await tx.person.updateMany({
          where: { userId, isArchived: false },
          data: { isArchived: true },
        });
        counts.people = res.count;
      }
    });

    const completed = await this.prisma.dataJob.update({
      where: { id: job.id },
      data: {
        status: 'completed',
        completedAt: new Date(),
        params: { scope: dto.scope, counts },
      },
    });

    await this.audit.log({
      userId,
      action: 'data_deleted',
      targetType: 'data_job',
      targetId: job.id,
      metadata: { scope: dto.scope, counts },
    });

    return { job_id: completed.id, status: completed.status, counts };
  }

  async getDataJob(userId: string, jobId: string) {
    const job = await this.prisma.dataJob.findFirst({ where: { id: jobId, userId } });
    if (!job) throw new NotFoundException('Data job not found');
    return {
      job_id: job.id,
      job_type: job.jobType,
      status: job.status,
      params: job.params,
      result_url: job.resultUrl,
      error: job.error,
      created_at: job.createdAt,
      completed_at: job.completedAt,
    };
  }

  private scopeToJobType(scope: DeleteDataDto['scope']): DataJobType {
    switch (scope) {
      case 'sessions':
        return 'delete_sessions';
      case 'memories':
        return 'delete_memories';
      case 'people':
        // People deletion also removes their sessions; tracked as delete_sessions
        // with the true scope recorded in params.
        return 'delete_sessions';
      case 'all':
        return 'delete_all';
      default:
        return 'delete_all';
    }
  }

  private serializeUser(user: {
    id: string;
    email: string;
    displayName: string | null;
    timezone: string;
    status: string;
    emailVerifiedAt: Date | null;
    createdAt: Date;
  }) {
    return {
      id: user.id,
      email: user.email,
      display_name: user.displayName,
      timezone: user.timezone,
      status: user.status,
      email_verified_at: user.emailVerifiedAt,
      created_at: user.createdAt,
    };
  }

  private serializeSettings(s: UserSettings) {
    return {
      id: s.id,
      default_memory_mode: s.defaultMemoryMode,
      sensitive_memory_default: s.sensitiveMemoryDefault,
      default_input_language: s.defaultInputLanguage,
      default_output_language: s.defaultOutputLanguage,
      default_tone: s.defaultTone,
      telemetry_opt_in: s.telemetryOptIn,
      auto_delete_screenshots: s.autoDeleteScreenshots,
      updated_at: s.updatedAt,
    };
  }
}
