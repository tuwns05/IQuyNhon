import { Injectable } from '@nestjs/common';
import { and, eq, isNull, or } from 'drizzle-orm';
import { DatabaseService } from '../../database/database.service.js';
import {
  agencies,
  refreshTokens,
  users,
  type NewRefreshTokenRow,
  type NewUserRow,
  type RefreshTokenRow,
  type UserRow,
} from '../../database/schema/index.js';
import type { AgencySummary } from './utils/user-serializer.util.js';

export interface UserWithAgency {
  user: UserRow;
  agency: AgencySummary | null;
}

@Injectable()
export class AuthRepository {
  constructor(private readonly databaseService: DatabaseService) {}

  async findUserByPhoneOrEmail(
    phone: string | null,
    email: string | null,
  ): Promise<UserRow | null> {
    const conditions = [];
    if (phone) {
      conditions.push(eq(users.phone, phone));
    }
    if (email) {
      conditions.push(eq(users.email, email));
    }
    if (conditions.length === 0) {
      return null;
    }

    const [row] = await this.databaseService.db
      .select()
      .from(users)
      .where(conditions.length === 1 ? conditions[0] : or(...conditions))
      .limit(1);

    return row ?? null;
  }

  async findUserByIdWithAgency(userId: number): Promise<UserWithAgency | null> {
    const [row] = await this.databaseService.db
      .select({
        user: users,
        agency: {
          id: agencies.id,
          code: agencies.code,
          name: agencies.name,
        },
      })
      .from(users)
      .leftJoin(agencies, eq(users.agencyId, agencies.id))
      .where(eq(users.id, userId))
      .limit(1);

    if (!row) {
      return null;
    }

    return {
      user: row.user,
      agency: row.agency?.id ? row.agency : null,
    };
  }

  async createUser(input: NewUserRow): Promise<UserRow> {
    const [created] = await this.databaseService.db
      .insert(users)
      .values(input)
      .returning();
    return created;
  }

  async insertRefreshToken(
    input: NewRefreshTokenRow,
  ): Promise<RefreshTokenRow> {
    const [created] = await this.databaseService.db
      .insert(refreshTokens)
      .values(input)
      .returning();
    return created;
  }

  async findRefreshTokenByHash(
    tokenHash: string,
  ): Promise<RefreshTokenRow | null> {
    const [row] = await this.databaseService.db
      .select()
      .from(refreshTokens)
      .where(eq(refreshTokens.tokenHash, tokenHash))
      .limit(1);
    return row ?? null;
  }

  async rotateRefreshToken(
    oldTokenId: number,
    nextToken: NewRefreshTokenRow,
  ): Promise<RefreshTokenRow | null> {
    return this.databaseService.db.transaction(async (tx) => {
      const revoked = await tx
        .update(refreshTokens)
        .set({ revokedAt: new Date() })
        .where(
          and(
            eq(refreshTokens.id, oldTokenId),
            isNull(refreshTokens.revokedAt),
          ),
        )
        .returning({ id: refreshTokens.id });

      if (revoked.length === 0) {
        await tx
          .update(refreshTokens)
          .set({ revokedAt: new Date() })
          .where(
            and(
              eq(refreshTokens.familyId, nextToken.familyId),
              isNull(refreshTokens.revokedAt),
            ),
          );
        return null;
      }

      const [inserted] = await tx
        .insert(refreshTokens)
        .values(nextToken)
        .returning();

      await tx
        .update(refreshTokens)
        .set({ replacedByTokenId: inserted.id })
        .where(eq(refreshTokens.id, oldTokenId));

      return inserted;
    });
  }

  async revokeRefreshTokenByHashForUser(
    tokenHash: string,
    userId: number,
  ): Promise<boolean> {
    const updated = await this.databaseService.db
      .update(refreshTokens)
      .set({ revokedAt: new Date() })
      .where(
        and(
          eq(refreshTokens.tokenHash, tokenHash),
          eq(refreshTokens.userId, userId),
          isNull(refreshTokens.revokedAt),
        ),
      )
      .returning({ id: refreshTokens.id });

    return updated.length > 0;
  }

  async revokeTokenFamily(familyId: string): Promise<number> {
    const updated = await this.databaseService.db
      .update(refreshTokens)
      .set({ revokedAt: new Date() })
      .where(
        and(
          eq(refreshTokens.familyId, familyId),
          isNull(refreshTokens.revokedAt),
        ),
      )
      .returning({ id: refreshTokens.id });

    return updated.length;
  }

  async revokeAllActiveTokensForUser(userId: number): Promise<number> {
    const updated = await this.databaseService.db
      .update(refreshTokens)
      .set({ revokedAt: new Date() })
      .where(
        and(eq(refreshTokens.userId, userId), isNull(refreshTokens.revokedAt)),
      )
      .returning({ id: refreshTokens.id });

    return updated.length;
  }

  async updatePasswordAndRevokeTokens(
    userId: number,
    newPasswordHash: string,
  ): Promise<void> {
    await this.databaseService.db.transaction(async (tx) => {
      await tx
        .update(users)
        .set({ passwordHash: newPasswordHash })
        .where(eq(users.id, userId));

      await tx
        .update(refreshTokens)
        .set({ revokedAt: new Date() })
        .where(
          and(
            eq(refreshTokens.userId, userId),
            isNull(refreshTokens.revokedAt),
          ),
        );
    });
  }
}
