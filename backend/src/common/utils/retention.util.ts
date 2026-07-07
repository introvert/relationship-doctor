import { RetentionPolicy } from '@prisma/client';

const DAY_MS = 24 * 60 * 60 * 1000;

/**
 * Compute the expiry timestamp for a record given its retention policy.
 * - delete_after_processing: purged immediately after processing (no long expiry)
 * - session_only: kept for 30 days
 * - user_saved / approved_memory_source: retained (no auto-expiry)
 */
export function computeExpiresAt(policy: RetentionPolicy, from: Date = new Date()): Date | null {
  switch (policy) {
    case 'delete_after_processing':
      return new Date(from.getTime() + DAY_MS); // short grace window
    case 'session_only':
      return new Date(from.getTime() + 30 * DAY_MS);
    case 'user_saved':
    case 'approved_memory_source':
      return null;
    default:
      return new Date(from.getTime() + 30 * DAY_MS);
  }
}

/** Whether stored content should be considered expired/purged now. */
export function isExpired(expiresAt: Date | null | undefined, now: Date = new Date()): boolean {
  return !!expiresAt && expiresAt.getTime() <= now.getTime();
}
