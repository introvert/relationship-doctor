import { Injectable, NotFoundException } from '@nestjs/common';
import { Person } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { AuditService } from '../../common/services/audit.service';
import { CreatePersonDto, UpdatePersonDto } from './dto/people.dto';

@Injectable()
export class PeopleService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
  ) {}

  async list(userId: string) {
    const people = await this.prisma.person.findMany({
      where: { userId, isArchived: false },
      orderBy: { createdAt: 'desc' },
    });
    return people.map((p) => this.serialize(p));
  }

  async create(userId: string, dto: CreatePersonDto) {
    const person = await this.prisma.person.create({
      data: {
        userId,
        displayName: dto.display_name,
        relationshipCategory: dto.relationship_category,
        relationshipSubtype: dto.relationship_subtype,
        pronouns: dto.pronouns,
        notes: dto.notes,
        defaultMemoryMode: dto.default_memory_mode,
      },
    });
    await this.audit.log({
      userId,
      action: 'person_created',
      targetType: 'person',
      targetId: person.id,
    });
    return this.serialize(person);
  }

  async get(userId: string, id: string) {
    const person = await this.findOwned(userId, id);
    return this.serialize(person);
  }

  async update(userId: string, id: string, dto: UpdatePersonDto) {
    await this.findOwned(userId, id);
    const person = await this.prisma.person.update({
      where: { id },
      data: {
        displayName: dto.display_name,
        relationshipCategory: dto.relationship_category,
        relationshipSubtype: dto.relationship_subtype,
        pronouns: dto.pronouns,
        notes: dto.notes,
        defaultMemoryMode: dto.default_memory_mode,
      },
    });
    return this.serialize(person);
  }

  async remove(userId: string, id: string) {
    await this.findOwned(userId, id);
    await this.prisma.person.update({ where: { id }, data: { isArchived: true } });
    await this.audit.log({
      userId,
      action: 'person_archived',
      targetType: 'person',
      targetId: id,
    });
    return { id, archived: true };
  }

  async memories(userId: string, id: string) {
    await this.findOwned(userId, id);
    const memories = await this.prisma.memory.findMany({
      where: { userId, personId: id, status: 'active' },
      orderBy: { createdAt: 'desc' },
    });
    return memories.map((m) => ({
      id: m.id,
      memory_type: m.memoryType,
      content: m.content,
      sensitivity: m.sensitivity,
      status: m.status,
      usage_count: m.usageCount,
      last_used_at: m.lastUsedAt,
      created_at: m.createdAt,
    }));
  }

  private async findOwned(userId: string, id: string): Promise<Person> {
    const person = await this.prisma.person.findFirst({ where: { id, userId } });
    if (!person) throw new NotFoundException('Person not found');
    return person;
  }

  private serialize(p: Person) {
    return {
      id: p.id,
      display_name: p.displayName,
      relationship_category: p.relationshipCategory,
      relationship_subtype: p.relationshipSubtype,
      pronouns: p.pronouns,
      notes: p.notes,
      default_memory_mode: p.defaultMemoryMode,
      is_archived: p.isArchived,
      created_at: p.createdAt,
      updated_at: p.updatedAt,
    };
  }
}
