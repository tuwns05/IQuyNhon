import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  UnauthorizedException,
} from '@nestjs/common';
import bcrypt from 'bcryptjs';
import type { RefreshTokenRow, UserRow } from '../../database/schema/index.js';
import type { AuthRepository } from './auth.repository.js';
import { AuthService } from './auth.service.js';
import type { TokenService } from './token.service.js';
import { hashRefreshToken } from './utils/identifier.util.js';

function createUserRow(overrides: Partial<UserRow> = {}): UserRow {
  return {
    id: 1,
    fullName: 'Nguyễn Văn A',
    phone: '0901234567',
    email: 'citizen@iquynhon.vn',
    passwordHash: bcrypt.hashSync('Password@123', 4),
    role: 'citizen',
    agencyId: null,
    managedWard: null,
    homeWard: 'Quy Nhơn',
    phoneVerifiedAt: null,
    urgentBlockedUntil: null,
    isActive: true,
    fcmToken: null,
    createdAt: new Date('2026-12-27T00:00:00.000Z'),
    ...overrides,
  };
}

function createRefreshRow(
  overrides: Partial<RefreshTokenRow> = {},
): RefreshTokenRow {
  return {
    id: 10,
    userId: 1,
    tokenHash: hashRefreshToken('valid-refresh-token-value-123456'),
    familyId: 'family-uuid-1',
    deviceInfo: null,
    expiresAt: new Date(Date.now() + 86400 * 1000),
    revokedAt: null,
    replacedByTokenId: null,
    createdAt: new Date('2026-12-27T00:00:00.000Z'),
    ...overrides,
  };
}

describe('AuthService', () => {
  const repositoryMock = {
    findUserByPhoneOrEmail: vi.fn(),
    findUserByIdWithAgency: vi.fn(),
    createUser: vi.fn(),
    insertRefreshToken: vi.fn(),
    findRefreshTokenByHash: vi.fn(),
    rotateRefreshToken: vi.fn(),
    revokeRefreshTokenByHashForUser: vi.fn(),
    revokeTokenFamily: vi.fn(),
    revokeAllActiveTokensForUser: vi.fn(),
    updatePasswordAndRevokeTokens: vi.fn(),
  };

  const tokenServiceMock = {
    signAccessToken: vi
      .fn()
      .mockResolvedValue({ accessToken: 'signed-access-jwt', expiresIn: 900 }),
    createRefreshToken: vi.fn().mockReturnValue({
      rawToken: 'new-opaque-refresh-token-value-12345',
      tokenHash: hashRefreshToken('new-opaque-refresh-token-value-12345'),
      expiresAt: new Date(Date.now() + 7 * 86400 * 1000),
    }),
  };

  const service = new AuthService(
    repositoryMock as unknown as AuthRepository,
    tokenServiceMock as unknown as TokenService,
  );

  beforeEach(() => {
    vi.clearAllMocks();
  });

  it('rejects register when both phone and email are missing', async () => {
    await expect(
      service.register({
        fullName: 'Test User',
        password: 'Password@123',
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('rejects register when phone or email already exists', async () => {
    repositoryMock.findUserByPhoneOrEmail.mockResolvedValue(createUserRow());

    await expect(
      service.register({
        fullName: 'Test User',
        email: 'citizen@iquynhon.vn',
        password: 'Password@123',
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('registers citizen with normalized email/phone and never exposes passwordHash', async () => {
    repositoryMock.findUserByPhoneOrEmail.mockResolvedValue(null);
    repositoryMock.createUser.mockImplementation(
      async (input: Partial<UserRow>) =>
        createUserRow({
          phone: input.phone ?? null,
          email: input.email ?? null,
          passwordHash: input.passwordHash,
        }),
    );
    repositoryMock.insertRefreshToken.mockResolvedValue(createRefreshRow());

    const result = await service.register({
      fullName: 'Nguyễn Văn A',
      phone: '+84 901-234-567',
      email: '  Citizen@IQuyNhon.VN ',
      password: 'Password@123',
      homeWard: 'Quy Nhơn',
    });

    expect(repositoryMock.createUser).toHaveBeenCalledWith(
      expect.objectContaining({
        phone: '0901234567',
        email: 'citizen@iquynhon.vn',
        role: 'citizen',
        agencyId: null,
      }),
    );
    expect(result.accessToken).toBe('signed-access-jwt');
    expect(result.refreshToken).toBe('new-opaque-refresh-token-value-12345');
    expect('passwordHash' in result.user).toBe(false);
  });

  it('rejects login for wrong password with 401', async () => {
    repositoryMock.findUserByPhoneOrEmail.mockResolvedValue(createUserRow());

    await expect(
      service.login({
        identifier: 'citizen@iquynhon.vn',
        password: 'WrongPassword!',
      }),
    ).rejects.toThrow(UnauthorizedException);
  });

  it('rejects login for deactivated user with 403', async () => {
    repositoryMock.findUserByPhoneOrEmail.mockResolvedValue(
      createUserRow({ isActive: false }),
    );

    await expect(
      service.login({
        identifier: 'citizen@iquynhon.vn',
        password: 'Password@123',
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('revokes entire token family and throws 401 on refresh token reuse attack', async () => {
    repositoryMock.findRefreshTokenByHash.mockResolvedValue(
      createRefreshRow({
        revokedAt: new Date('2026-12-26T10:00:00.000Z'),
        familyId: 'compromised-family-id',
      }),
    );

    await expect(
      service.refresh({ refreshToken: 'valid-refresh-token-value-123456' }),
    ).rejects.toThrow(UnauthorizedException);
    expect(repositoryMock.revokeTokenFamily).toHaveBeenCalledWith(
      'compromised-family-id',
    );
  });

  it('revokes all tokens and throws 403 when refreshing for a deactivated user', async () => {
    repositoryMock.findRefreshTokenByHash.mockResolvedValue(createRefreshRow());
    repositoryMock.findUserByIdWithAgency.mockResolvedValue({
      user: createUserRow({ isActive: false }),
      agency: null,
    });

    await expect(
      service.refresh({ refreshToken: 'valid-refresh-token-value-123456' }),
    ).rejects.toThrow(ForbiddenException);
    expect(repositoryMock.revokeAllActiveTokensForUser).toHaveBeenCalledWith(1);
  });

  it('rotates valid refresh token preserving familyId and omitting passwordHash', async () => {
    repositoryMock.findRefreshTokenByHash.mockResolvedValue(
      createRefreshRow({ familyId: 'family-keep-123' }),
    );
    repositoryMock.findUserByIdWithAgency.mockResolvedValue({
      user: createUserRow(),
      agency: null,
    });
    repositoryMock.rotateRefreshToken.mockResolvedValue(
      createRefreshRow({ id: 11, familyId: 'family-keep-123' }),
    );

    const result = await service.refresh({
      refreshToken: 'valid-refresh-token-value-123456',
    });

    expect(repositoryMock.rotateRefreshToken).toHaveBeenCalledWith(
      10,
      expect.objectContaining({ familyId: 'family-keep-123', userId: 1 }),
    );
    expect(result.refreshToken).toBe('new-opaque-refresh-token-value-12345');
    expect('passwordHash' in result.user).toBe(false);
  });

  it('throws 401 when concurrent rotation detects token was already revoked', async () => {
    repositoryMock.findRefreshTokenByHash.mockResolvedValue(
      createRefreshRow({ familyId: 'raced-family-123' }),
    );
    repositoryMock.findUserByIdWithAgency.mockResolvedValue({
      user: createUserRow(),
      agency: null,
    });
    repositoryMock.rotateRefreshToken.mockResolvedValue(null);

    await expect(
      service.refresh({ refreshToken: 'valid-refresh-token-value-123456' }),
    ).rejects.toThrow(UnauthorizedException);
  });

  it('changes password and revokes all active tokens', async () => {
    repositoryMock.findUserByIdWithAgency.mockResolvedValue({
      user: createUserRow(),
      agency: null,
    });

    const result = await service.changePassword(1, {
      currentPassword: 'Password@123',
      newPassword: 'NewPassword@456',
    });

    expect(result).toEqual({ changed: true });
    expect(repositoryMock.updatePasswordAndRevokeTokens).toHaveBeenCalledWith(
      1,
      expect.any(String),
    );
  });

  it('rejects getMe for deactivated user with 403', async () => {
    repositoryMock.findUserByIdWithAgency.mockResolvedValue({
      user: createUserRow({ isActive: false }),
      agency: null,
    });

    await expect(service.getMe(1)).rejects.toThrow(ForbiddenException);
  });
});
