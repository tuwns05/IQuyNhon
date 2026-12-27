import { Injectable } from '@nestjs/common';
import { and, count, desc, eq, ilike, isNull, or, type SQL } from 'drizzle-orm';
import { DatabaseService } from '../../database/database.service.js';
import {
  agencies,
  refreshTokens,
  users,
  type NewUserRow,
  type UserRow,
} from '../../database/schema/index.js';
import type { UserRole } from '../../database/schema/enums.js';
import type { AgencySummary } from '../auth/utils/user-serializer.util.js';

export interface UserWithAgency {
  user: UserRow;
  agency: AgencySummary | null;
}

export interface ListUsersFilters {
  role?: UserRole;
  agencyId?: number;
  isActive?: boolean;
  search?: string;
  page: number;
  limit: number;
}

export interface UpdateUserData {
  fullName?: string;
  role?: UserRole;
  agencyId?: number | null;
  managedWard?: string | null;
  homeWard?: string | null;
  fcmToken?: string | null;
  isActive?: boolean;
}

@Injectable()
export class UsersRepository {
  constructor(private readonly databaseService: DatabaseService) {}

  async findManyPaginated(
    filters: ListUsersFilters,
  ): Promise<{ items: UserWithAgency[]; total: number }> {
    const conditions: SQL[] = [];
    if (filters.role) {
      conditions.push(eq(users.role, filters.role));
    }
    if (filters.agencyId !== undefined) {
      conditions.push(eq(users.agencyId, filters.agencyId));
    }
    if (filters.isActive !== undefined) {
      conditions.push(eq(users.isActive, filters.isActive));
    }
    if (filters.search) {
      const pattern = `%${filters.search}%`;
      const searchCond = or(
        ilike(users.fullName, pattern),
        ilike(users.email, pattern),
        ilike(users.phone, pattern),
      );
      if (searchCond) {
        conditions.push(searchCond);
      }
    }

    const whereClause = conditions.length > 0 ? and(...conditions) : undefined;
    const offset = (filters.page - 1) * filters.limit;

    const [{ total }] = await this.databaseService.db
      .select({ total: count() })
      .from(users)
      .where(whereClause);

    const rows = await this.databaseService.db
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
      .where(whereClause)
      .orderBy(desc(users.createdAt), desc(users.id))
      .limit(filters.limit)
      .offset(offset);

    return {
      total: Number(total),
      items: rows.map((row) => ({
        user: row.user,
        agency: row.agency?.id ? row.agency : null,
      })),
    };
  }

  async findByIdWithAgency(id: number): Promise<UserWithAgency | null> {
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
      .where(eq(users.id, id))
      .limit(1);

    if (!row) {
      return null;
    }

    return {
      user: row.user,
      agency: row.agency?.id ? row.agency : null,
    };
  }

  async findByPhoneOrEmail(
    phone: string | null,
    email: string | null,
  ): Promise<UserRow | null> {
    const conditions: SQL[] = [];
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

  async create(input: NewUserRow): Promise<UserRow> {
    const [created] = await this.databaseService.db
      .insert(users)
      .values(input)
      .returning();
    return created;
  }

  async update(id: number, data: UpdateUserData): Promise<UserRow | null> {
    const [updated] = await this.databaseService.db
      .update(users)
      .set(data)
      .where(eq(users.id, id))
      .returning();
    return updated ?? null;
  }

  async updateAndRevokeTokens(
    id: number,
    data: UpdateUserData,
  ): Promise<UserRow | null> {
    return this.databaseService.db.transaction(async (tx) => {
      const [updated] = await tx
        .update(users)
        .set(data)
        .where(eq(users.id, id))
        .returning();

      if (updated) {
        await tx
          .update(refreshTokens)
          .set({ revokedAt: new Date() })
          .where(
            and(
              eq(refreshTokens.userId, id),
              isNull(refreshTokens.revokedAt),
            ),
          );
      }

      return updated ?? null;
    });
  }
}
