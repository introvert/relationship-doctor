import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { RetentionPolicy } from '@prisma/client';
import { promises as fs } from 'fs';
import { join, extname } from 'path';
import { randomUUID } from 'crypto';
import { PrismaService } from '../../prisma/prisma.service';
import { SessionsService } from './sessions.service';
import {
  contentFingerprint,
  normalizeText,
  sha256Hex,
} from '../../common/utils/hash.util';
import { computeExpiresAt } from '../../common/utils/retention.util';
import { CreateScreenshotInputDto, CreateTextInputDto } from './dto/inputs.dto';

@Injectable()
export class InputsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly sessions: SessionsService,
    private readonly config: ConfigService,
  ) {}

  async addText(userId: string, sessionId: string, dto: CreateTextInputDto) {
    await this.sessions.findOwned(userId, sessionId);

    const normalized = normalizeText(dto.raw_text);
    const retentionPolicy: RetentionPolicy = dto.retention_policy ?? 'session_only';

    const input = await this.prisma.sessionInput.create({
      data: {
        sessionId,
        userId,
        inputType: 'pasted_text',
        retentionPolicy,
        rawText: normalized,
        typedContext: dto.typed_context,
        ocrStatus: 'not_needed',
        inputHash: sha256Hex(normalized),
        contentFingerprint: contentFingerprint(normalized),
        charCount: normalized.length,
        expiresAt: computeExpiresAt(retentionPolicy),
      },
    });

    return this.serialize(input.id, {
      input_type: input.inputType,
      retention_policy: input.retentionPolicy,
      input_hash: input.inputHash,
      content_fingerprint: input.contentFingerprint,
      char_count: input.charCount,
      ocr_status: input.ocrStatus,
      expires_at: input.expiresAt,
      created_at: input.createdAt,
    });
  }

  async addScreenshot(
    userId: string,
    sessionId: string,
    file: Express.Multer.File,
    dto: CreateScreenshotInputDto,
  ) {
    await this.sessions.findOwned(userId, sessionId);

    // Screenshots default to delete_after_processing (privacy).
    const retentionPolicy: RetentionPolicy = dto.retention_policy ?? 'delete_after_processing';

    // Persist to local disk (simulated object storage).
    const dir = this.config.get<string>('storageDir') ?? './storage/uploads';
    await fs.mkdir(dir, { recursive: true });
    const safeExt = extname(file.originalname || '').slice(0, 10) || '.png';
    const key = `${randomUUID()}${safeExt}`;
    const absPath = join(dir, key);
    await fs.writeFile(absPath, file.buffer);
    const fileUrl = `file://${absPath}`;

    let input = await this.prisma.sessionInput.create({
      data: {
        sessionId,
        userId,
        inputType: 'screenshot',
        retentionPolicy,
        fileUrl,
        ocrStatus: 'pending',
        expiresAt: computeExpiresAt(retentionPolicy),
      },
    });

    // Stub OCR — synchronous, no network. Produces deterministic placeholder text.
    const ocrText = this.stubOcr(file);
    const normalized = normalizeText(ocrText);
    input = await this.prisma.sessionInput.update({
      where: { id: input.id },
      data: {
        ocrStatus: 'completed',
        ocrText: normalized,
        inputHash: sha256Hex(normalized),
        contentFingerprint: contentFingerprint(normalized),
        charCount: normalized.length,
      },
    });

    return this.serialize(input.id, {
      input_type: input.inputType,
      retention_policy: input.retentionPolicy,
      ocr_status: input.ocrStatus,
      char_count: input.charCount,
      input_hash: input.inputHash,
      content_fingerprint: input.contentFingerprint,
      expires_at: input.expiresAt,
      created_at: input.createdAt,
    });
  }

  /**
   * Deterministic stub OCR. Real OCR would read the image; here we synthesize a
   * transcript-like string so the downstream pipeline has content to analyze.
   */
  private stubOcr(file: Express.Multer.File): string {
    const sizeKb = Math.round((file.size ?? file.buffer.length) / 1024);
    return `[[ocr:${file.originalname || 'screenshot'}]] Extracted message content (${sizeKb}KB image). This is stubbed OCR output standing in for the recognized text of the uploaded screenshot.`;
  }

  private serialize(id: string, rest: Record<string, unknown>) {
    return { id, ...rest };
  }
}
