import { Inject, Injectable, UnauthorizedException } from '@nestjs/common';
import { SignJWT, jwtVerify } from 'jose';
import type { AuthUser } from '../../common/types/auth-user.interface.js';
import { APP_CONFIG, type AppConfig } from '../../config/app.config.js';
import { USER_ROLES, type UserRole } from '../../database/schema/enums.js';
import {
  generateOpaqueRefreshToken,
  hashRefreshToken,
} from './utils/identifier.util.js';

const UNIT_TO_SECONDS: Record<string, number> = {
  s: 1,
  m: 60,
  h: 3600,
  d: 86400,
};

function parseDurationToSeconds(duration: string): number {
  const match = /^(\d+)([smhd])$/.exec(duration);
  if (!match) {
    return 900;
  }
  const amount = Number.parseInt(match[1], 10);
  const multiplier = UNIT_TO_SECONDS[match[2]] ?? 1;
  return amount * multiplier;
}

export interface SignedAccessToken {
  accessToken: string;
  expiresIn: number;
}

export interface CreatedRefreshToken {
  rawToken: string;
  tokenHash: string;
  expiresAt: Date;
}

@Injectable()
export class TokenService {
  private readonly secretKey: Uint8Array;
  private readonly accessExpiresInSeconds: number;
  private readonly refreshExpiresInMs: number;

  constructor(@Inject(APP_CONFIG) config: AppConfig) {
    this.secretKey = new TextEncoder().encode(config.jwtAccessSecret);
    this.accessExpiresInSeconds = parseDurationToSeconds(
      config.jwtAccessExpiresIn,
    );
    this.refreshExpiresInMs = config.jwtRefreshExpiresInDays * 86400 * 1000;
  }

  async signAccessToken(user: AuthUser): Promise<SignedAccessToken> {
    const accessToken = await new SignJWT({
      role: user.role,
      agencyId: user.agencyId,
      managedWard: user.managedWard,
    })
      .setProtectedHeader({ alg: 'HS256' })
      .setSubject(String(user.id))
      .setIssuedAt()
      .setExpirationTime(`${this.accessExpiresInSeconds}s`)
      .sign(this.secretKey);

    return {
      accessToken,
      expiresIn: this.accessExpiresInSeconds,
    };
  }

  async verifyAccessToken(token: string): Promise<AuthUser> {
    try {
      const { payload } = await jwtVerify(token, this.secretKey, {
        algorithms: ['HS256'],
      });

      const sub = payload.sub;
      if (typeof sub !== 'string' || !/^[1-9]\d*$/.test(sub)) {
        throw new UnauthorizedException('Invalid access token payload');
      }
      const userId = Number.parseInt(sub, 10);
      const role = payload.role;

      if (
        !Number.isSafeInteger(userId) ||
        typeof role !== 'string' ||
        !USER_ROLES.includes(role as UserRole)
      ) {
        throw new UnauthorizedException('Invalid access token payload');
      }

      const agencyId =
        typeof payload.agencyId === 'number' &&
        Number.isInteger(payload.agencyId)
          ? payload.agencyId
          : null;
      const managedWard =
        typeof payload.managedWard === 'string' ? payload.managedWard : null;

      return {
        id: userId,
        role: role as UserRole,
        agencyId,
        managedWard,
      };
    } catch (error) {
      if (error instanceof UnauthorizedException) {
        throw error;
      }
      throw new UnauthorizedException('Invalid or expired access token');
    }
  }

  createRefreshToken(): CreatedRefreshToken {
    const rawToken = generateOpaqueRefreshToken();
    const tokenHash = hashRefreshToken(rawToken);
    const expiresAt = new Date(Date.now() + this.refreshExpiresInMs);
    return { rawToken, tokenHash, expiresAt };
  }
}
