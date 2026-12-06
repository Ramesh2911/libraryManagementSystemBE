import crypto from 'crypto';
import { redis } from '../config/redis';

/**
 * Mobile verification records (owner/student flows) + password-setup link tokens.
 * Tokens are single-use, short-lived; only SHA-256 hashes are stored for setup links.
 */

const VERIFY_TTL_SECONDS = 15 * 60; // verification record valid 15 min
const SETUP_TTL_SECONDS = 30 * 60; // password setup link valid 30 min

export interface VerificationRecord {
  verificationId: string;
  phone: string;
  purpose: 'owner_student_create' | 'student_self_register';
  tenantId?: string;
  verified: boolean;
  createdAt: string;
}

const verifyKey = (token: string) => `mverify:${token}`;
const verifyIdKey = (verificationId: string) => `mverify:id:${verificationId}`;
const verifyPhoneKey = (phone: string) => `mverify:phone:${phone}`;
const setupKey = (hash: string) => `pwsetup:${hash}`;

export function sha256(value: string): string {
  return crypto.createHash('sha256').update(value).digest('hex');
}

/** Create an unverified verification record; returns id + short-lived token. */
export async function createVerification(
  phone: string,
  purpose: VerificationRecord['purpose'],
  tenantId?: string
): Promise<{ verificationId: string; verificationToken: string }> {
  const verificationId = `verification_${crypto.randomBytes(8).toString('hex')}`;
  const verificationToken = crypto.randomBytes(24).toString('hex');
  const record: VerificationRecord = {
    verificationId,
    phone,
    purpose,
    tenantId,
    verified: false,
    createdAt: new Date().toISOString(),
  };
  await redis.set(verifyKey(verificationToken), JSON.stringify(record), 'EX', VERIFY_TTL_SECONDS);
  // indexes so verify-by-phone and verify-by-id path variants both work
  await redis.set(verifyIdKey(verificationId), verificationToken, 'EX', VERIFY_TTL_SECONDS);
  await redis.set(verifyPhoneKey(phone), verificationToken, 'EX', VERIFY_TTL_SECONDS);
  return { verificationId, verificationToken };
}

export async function getVerification(verificationToken: string): Promise<VerificationRecord | null> {
  const raw = await redis.get(verifyKey(verificationToken));
  return raw ? (JSON.parse(raw) as VerificationRecord) : null;
}

export async function getVerificationTokenById(verificationId: string): Promise<string | null> {
  return redis.get(verifyIdKey(verificationId));
}

export async function getVerificationTokenByPhone(phone: string): Promise<string | null> {
  return redis.get(verifyPhoneKey(phone));
}

/** Mark verified after OTP check. Returns the record or null. */
export async function markVerified(verificationToken: string): Promise<VerificationRecord | null> {
  const record = await getVerification(verificationToken);
  if (!record) return null;
  record.verified = true;
  await redis.set(verifyKey(verificationToken), JSON.stringify(record), 'EX', VERIFY_TTL_SECONDS);
  return record;
}

/** Consume verification (single-use) after successful student creation. */
export async function consumeVerification(verificationToken: string): Promise<void> {
  const record = await getVerification(verificationToken);
  await redis.del(verifyKey(verificationToken));
  if (record) {
    await redis.del(verifyIdKey(record.verificationId));
    await redis.del(verifyPhoneKey(record.phone));
  }
}

/**
 * Issue a password-setup token (hash stored, raw returned for delivery).
 */
export async function issuePasswordSetupToken(studentId: string, tenantId: string): Promise<string> {
  const token = crypto.randomBytes(32).toString('hex');
  await redis.set(
    setupKey(sha256(token)),
    JSON.stringify({ studentId, tenantId, createdAt: new Date().toISOString() }),
    'EX',
    SETUP_TTL_SECONDS
  );
  return token;
}

export interface SetupTokenPayload {
  studentId: string;
  tenantId: string;
}

/** Look up setup token payload WITHOUT consuming. */
export async function peekPasswordSetupToken(token: string): Promise<SetupTokenPayload | null> {
  const raw = await redis.get(setupKey(sha256(token)));
  return raw ? (JSON.parse(raw) as SetupTokenPayload) : null;
}

/** Consume setup token (single-use). */
export async function consumePasswordSetupToken(token: string): Promise<SetupTokenPayload | null> {
  const payload = await peekPasswordSetupToken(token);
  if (payload) await redis.del(setupKey(sha256(token)));
  return payload;
}
