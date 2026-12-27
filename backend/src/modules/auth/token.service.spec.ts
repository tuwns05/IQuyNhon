import { UnauthorizedException } from '@nestjs/common';
import { SignJWT } from 'jose';
import type { AppConfig } from '../../config/app.config.js';
import { TokenService } from './token.service.js';

const testConfig: AppConfig = {
  port: 3000,
  nodeEnv: 'test',
  apiPrefix: 'api',
  corsOrigin: '*',
  swaggerEnabled: false,
  databaseUrl: undefined,
  minioEndpoint: undefined,
  minioAccessKey: undefined,
  minioSecretKey: undefined,
  minioBucket: undefined,
  jwtAccessSecret: 'test-jwt-secret-key-at-least-32-characters-long',
  jwtAccessExpiresIn: '15m',
  jwtRefreshExpiresInDays: 7,
};

describe('TokenService', () => {
  const service = new TokenService(testConfig);

  it('signs and verifies access token preserving AuthUser claims', async () => {
    const user = {
      id: 42,
      role: 'agency' as const,
      agencyId: 3,
      managedWard: 'Quy Nhơn Bắc',
    };

    const { accessToken, expiresIn } = await service.signAccessToken(user);

    expect(typeof accessToken).toBe('string');
    expect(expiresIn).toBe(900);
    await expect(service.verifyAccessToken(accessToken)).resolves.toEqual(user);
  });

  it('rejects tampered or invalid access token', async () => {
    await expect(service.verifyAccessToken('not.a.valid.jwt')).rejects.toThrow(
      UnauthorizedException,
    );
  });

  it('rejects access token whose sub claim contains trailing non-numeric characters', async () => {
    const key = new TextEncoder().encode(testConfig.jwtAccessSecret);
    const badToken = await new SignJWT({
      role: 'citizen',
      agencyId: null,
      managedWard: null,
    })
      .setProtectedHeader({ alg: 'HS256' })
      .setSubject('42abc')
      .setIssuedAt()
      .setExpirationTime('15m')
      .sign(key);

    await expect(service.verifyAccessToken(badToken)).rejects.toThrow(
      UnauthorizedException,
    );
  });

  it('creates unique opaque refresh token with SHA-256 hash and expiry date', () => {
    const first = service.createRefreshToken();
    const second = service.createRefreshToken();

    expect(first.rawToken).not.toBe(second.rawToken);
    expect(first.tokenHash).toMatch(/^[a-f0-9]{64}$/);
    expect(first.tokenHash).not.toBe(first.rawToken);
    expect(first.expiresAt.getTime()).toBeGreaterThan(Date.now());
  });
});
