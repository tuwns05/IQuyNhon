import { createHash, randomBytes } from 'node:crypto';

export function normalizeEmail(email: string): string {
  return email.trim().toLowerCase();
}

export function normalizePhone(phone: string): string {
  const compact = phone.trim().replaceAll(/[\s\-().]/g, '');
  if (compact.startsWith('+84')) {
    return `0${compact.slice(3)}`;
  }
  if (compact.startsWith('84') && compact.length >= 11) {
    return `0${compact.slice(2)}`;
  }
  return compact;
}

export function isEmailIdentifier(identifier: string): boolean {
  return identifier.includes('@');
}

export function generateOpaqueRefreshToken(): string {
  return randomBytes(48).toString('base64url');
}

export function hashRefreshToken(rawToken: string): string {
  return createHash('sha256').update(rawToken).digest('hex');
}
