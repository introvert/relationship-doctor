import { createHash } from 'crypto';

/** Deterministic SHA-256 hex of the exact content. */
export function sha256Hex(input: string): string {
  return createHash('sha256').update(input, 'utf8').digest('hex');
}

/**
 * A coarse content fingerprint: SHA-256 over a normalized form (lowercased,
 * whitespace-collapsed). Lets us detect near-duplicate inputs without storing
 * the raw content.
 */
export function contentFingerprint(input: string): string {
  const normalized = input.toLowerCase().replace(/\s+/g, ' ').trim();
  return createHash('sha256').update(normalized, 'utf8').digest('hex').slice(0, 32);
}

/** Trim and collapse internal whitespace runs. */
export function normalizeText(input: string): string {
  return input.replace(/[ \t]+/g, ' ').replace(/\n{3,}/g, '\n\n').trim();
}
