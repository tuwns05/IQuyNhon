import {
  generateOpaqueRefreshToken,
  hashRefreshToken,
  isEmailIdentifier,
  normalizeEmail,
  normalizePhone,
} from './identifier.util.js';

describe('identifier.util', () => {
  it('normalizes email to trimmed lowercase', () => {
    expect(normalizeEmail('  User.Name@IQuyNhon.VN  ')).toBe(
      'user.name@iquynhon.vn',
    );
  });

  it('normalizes +84 and whitespace/hyphen phone numbers to 0-prefix', () => {
    expect(normalizePhone('+84 900-000-001')).toBe('0900000001');
    expect(normalizePhone('84901234567')).toBe('0901234567');
    expect(normalizePhone(' 0912 345 678 ')).toBe('0912345678');
  });

  it('detects email vs phone identifiers', () => {
    expect(isEmailIdentifier('a@b.vn')).toBe(true);
    expect(isEmailIdentifier('0900000001')).toBe(false);
  });

  it('generates opaque refresh tokens and deterministic SHA-256 hashes', () => {
    const raw = generateOpaqueRefreshToken();
    expect(raw.length).toBeGreaterThanOrEqual(48);
    expect(hashRefreshToken(raw)).toBe(hashRefreshToken(raw));
    expect(hashRefreshToken(raw)).toMatch(/^[a-f0-9]{64}$/);
  });
});
