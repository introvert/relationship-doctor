import { Injectable, NotFoundException } from '@nestjs/common';
import { SessionOutput } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { UsageService } from '../../common/services/usage.service';
import { isExpired } from '../../common/utils/retention.util';
import { FeedbackDto, SelectedDto } from './dto/outputs.dto';

@Injectable()
export class OutputsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly usage: UsageService,
  ) {}

  async get(userId: string, id: string) {
    const output = await this.findOwned(userId, id);
    return this.serialize(output);
  }

  async explanation(userId: string, id: string) {
    const output = await this.findOwned(userId, id);
    const refs = await this.prisma.outputMemoryRef.findMany({
      where: { outputId: id, userId },
      include: { memory: true },
    });
    return {
      output_id: output.id,
      recommended_next_move: output.recommendedNextMove,
      stakes_level: output.stakesLevel,
      next_move_confidence: output.nextMoveConfidence,
      used_memories: refs.map((r) => ({
        id: r.memory.id,
        memory_type: r.memory.memoryType,
        content: r.memory.content,
        sensitivity: r.memory.sensitivity,
      })),
    };
  }

  async markCopied(userId: string, id: string) {
    const output = await this.findOwned(userId, id);
    const updated = await this.prisma.sessionOutput.update({
      where: { id: output.id },
      data: { copiedAt: new Date() },
    });
    await this.usage.emit({
      userId,
      eventType: 'output_copied',
      sessionId: output.sessionId,
      outputId: output.id,
    });
    return { id: updated.id, copied_at: updated.copiedAt };
  }

  async markSelected(userId: string, id: string, dto: SelectedDto) {
    const output = await this.findOwned(userId, id);
    const updated = await this.prisma.sessionOutput.update({
      where: { id: output.id },
      data: { selectedAt: new Date(), userEditedOutput: dto.user_edited_output },
    });
    await this.usage.emit({
      userId,
      eventType: 'output_selected',
      sessionId: output.sessionId,
      outputId: output.id,
      metadata: { user_edited: !!dto.user_edited_output },
    });
    return { id: updated.id, selected_at: updated.selectedAt };
  }

  async feedback(userId: string, id: string, dto: FeedbackDto) {
    const output = await this.findOwned(userId, id);
    const fb = await this.prisma.outputFeedback.create({
      data: {
        outputId: output.id,
        userId,
        rating: dto.rating,
        feedbackCategory: dto.feedback_category,
        note: dto.note,
      },
    });
    if (dto.feedback_category === 'too_harsh' || dto.feedback_category === 'wrong_read') {
      await this.prisma.sessionOutput.update({
        where: { id: output.id },
        data: { qualityStatus: 'user_flagged' },
      });
    }
    await this.usage.emit({
      userId,
      eventType: 'output_feedback',
      sessionId: output.sessionId,
      outputId: output.id,
      metadata: { rating: dto.rating ?? null, category: dto.feedback_category ?? null },
    });
    return { id: fb.id, created_at: fb.createdAt };
  }

  private async findOwned(userId: string, id: string): Promise<SessionOutput> {
    const output = await this.prisma.sessionOutput.findFirst({ where: { id, userId } });
    if (!output) throw new NotFoundException('Output not found');
    return output;
  }

  private serialize(o: SessionOutput) {
    const expired = isExpired(o.expiresAt);
    return {
      id: o.id,
      session_id: o.sessionId,
      output_type: o.outputType,
      adjustment_type: o.adjustmentType,
      quality_status: o.qualityStatus,
      here_is_the_read: expired ? null : o.hereIsTheRead,
      they_may_hear: expired ? null : o.theyMayHear,
      risk_summary: expired ? null : o.riskSummary,
      recommended_next_move: o.recommendedNextMove,
      next_move_confidence: o.nextMoveConfidence,
      stakes_level: o.stakesLevel,
      should_not_send: o.shouldNotSend,
      do_not_send_reason: o.doNotSendReason,
      best_reply: expired ? null : o.bestReply,
      pushback_reply: expired ? null : o.pushbackReply,
      variants: expired ? null : o.variants,
      copied_at: o.copiedAt,
      selected_at: o.selectedAt,
      content_available: !expired,
      created_at: o.createdAt,
    };
  }
}
