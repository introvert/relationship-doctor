import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Memory } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { AuditService } from '../../common/services/audit.service';
import { ApproveSuggestionDto, UpdateMemoryDto } from './dto/memory.dto';

@Injectable()
export class MemoryService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
  ) {}

  async list(userId: string) {
    const memories = await this.prisma.memory.findMany({
      where: { userId, status: { not: 'deleted' } },
      orderBy: { createdAt: 'desc' },
    });
    return memories.map((m) => this.serialize(m));
  }

  async get(userId: string, id: string) {
    const memory = await this.findOwned(userId, id);
    return this.serialize(memory);
  }

  async usage(userId: string, id: string) {
    const memory = await this.findOwned(userId, id);
    const refs = await this.prisma.outputMemoryRef.findMany({
      where: { memoryId: id, userId },
      orderBy: { createdAt: 'desc' },
      include: { output: true },
    });
    return {
      memory_id: memory.id,
      usage_count: memory.usageCount,
      last_used_at: memory.lastUsedAt,
      references: refs.map((r) => ({
        output_id: r.outputId,
        session_id: r.output.sessionId,
        used_at: r.createdAt,
      })),
    };
  }

  async update(userId: string, id: string, dto: UpdateMemoryDto) {
    await this.findOwned(userId, id);
    const memory = await this.prisma.memory.update({
      where: { id },
      data: {
        content: dto.content,
        memoryType: dto.memory_type,
        sensitivity: dto.sensitivity,
        status: dto.status,
      },
    });
    await this.audit.log({
      userId,
      action: 'memory_updated',
      targetType: 'memory',
      targetId: id,
    });
    return this.serialize(memory);
  }

  async remove(userId: string, id: string) {
    await this.findOwned(userId, id);
    await this.prisma.memory.update({ where: { id }, data: { status: 'deleted' } });
    await this.audit.log({
      userId,
      action: 'memory_deleted',
      targetType: 'memory',
      targetId: id,
    });
    return { id, deleted: true };
  }

  async approveSuggestion(userId: string, suggestionId: string, dto: ApproveSuggestionDto) {
    const suggestion = await this.prisma.memorySuggestion.findFirst({
      where: { id: suggestionId, userId },
    });
    if (!suggestion) throw new NotFoundException('Memory suggestion not found');
    if (suggestion.status !== 'pending') {
      throw new BadRequestException(`Suggestion already ${suggestion.status}`);
    }

    const edited =
      (dto.content !== undefined && dto.content !== suggestion.content) ||
      (dto.memory_type !== undefined && dto.memory_type !== suggestion.memoryType) ||
      (dto.sensitivity !== undefined && dto.sensitivity !== suggestion.sensitivity);

    const result = await this.prisma.$transaction(async (tx) => {
      const memory = await tx.memory.create({
        data: {
          userId,
          personId: dto.person_id ?? suggestion.personId,
          memoryType: dto.memory_type ?? suggestion.memoryType,
          content: dto.content ?? suggestion.content,
          sensitivity: dto.sensitivity ?? suggestion.sensitivity,
          status: 'active',
          sourceSuggestionId: suggestion.id,
        },
      });
      await tx.memorySuggestion.update({
        where: { id: suggestion.id },
        data: {
          status: edited ? 'edited_and_approved' : 'approved',
          approvedMemoryId: memory.id,
        },
      });
      return memory;
    });

    await this.audit.log({
      userId,
      action: 'memory_created',
      targetType: 'memory',
      targetId: result.id,
      metadata: { from_suggestion: suggestion.id, edited },
    });

    return { ...this.serialize(result), source_suggestion_id: suggestion.id };
  }

  async rejectSuggestion(userId: string, suggestionId: string) {
    const suggestion = await this.prisma.memorySuggestion.findFirst({
      where: { id: suggestionId, userId },
    });
    if (!suggestion) throw new NotFoundException('Memory suggestion not found');
    if (suggestion.status !== 'pending') {
      throw new BadRequestException(`Suggestion already ${suggestion.status}`);
    }
    await this.prisma.memorySuggestion.update({
      where: { id: suggestion.id },
      data: { status: 'rejected' },
    });
    await this.audit.log({
      userId,
      action: 'memory_suggestion_rejected',
      targetType: 'memory_suggestion',
      targetId: suggestion.id,
    });
    return { id: suggestion.id, status: 'rejected' };
  }

  private async findOwned(userId: string, id: string): Promise<Memory> {
    const memory = await this.prisma.memory.findFirst({
      where: { id, userId, status: { not: 'deleted' } },
    });
    if (!memory) throw new NotFoundException('Memory not found');
    return memory;
  }

  private serialize(m: Memory) {
    return {
      id: m.id,
      person_id: m.personId,
      memory_type: m.memoryType,
      content: m.content,
      sensitivity: m.sensitivity,
      status: m.status,
      usage_count: m.usageCount,
      last_used_at: m.lastUsedAt,
      created_at: m.createdAt,
      updated_at: m.updatedAt,
    };
  }
}
