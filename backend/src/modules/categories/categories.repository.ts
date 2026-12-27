import { Injectable } from '@nestjs/common';
import { asc, eq } from 'drizzle-orm';
import { DatabaseService } from '../../database/database.service.js';
import {
  agencies,
  categories,
  type CategoryRow,
} from '../../database/schema/index.js';
import type { AgencySummary } from '../auth/utils/user-serializer.util.js';

export interface CategoryWithAgency extends CategoryRow {
  defaultAgency: AgencySummary | null;
}

export interface UpdateCategoryData {
  name?: string;
  defaultAgencyId?: number | null;
}

@Injectable()
export class CategoriesRepository {
  constructor(private readonly databaseService: DatabaseService) {}

  async findAllWithAgency(): Promise<CategoryWithAgency[]> {
    const rows = await this.databaseService.db
      .select({
        id: categories.id,
        name: categories.name,
        defaultAgencyId: categories.defaultAgencyId,
        defaultAgency: {
          id: agencies.id,
          code: agencies.code,
          name: agencies.name,
        },
      })
      .from(categories)
      .leftJoin(agencies, eq(categories.defaultAgencyId, agencies.id))
      .orderBy(asc(categories.id));

    return rows.map((row) => ({
      id: row.id,
      name: row.name,
      defaultAgencyId: row.defaultAgencyId,
      defaultAgency: row.defaultAgency?.id ? row.defaultAgency : null,
    }));
  }

  async findByIdWithAgency(id: number): Promise<CategoryWithAgency | null> {
    const [row] = await this.databaseService.db
      .select({
        id: categories.id,
        name: categories.name,
        defaultAgencyId: categories.defaultAgencyId,
        defaultAgency: {
          id: agencies.id,
          code: agencies.code,
          name: agencies.name,
        },
      })
      .from(categories)
      .leftJoin(agencies, eq(categories.defaultAgencyId, agencies.id))
      .where(eq(categories.id, id))
      .limit(1);

    if (!row) {
      return null;
    }

    return {
      id: row.id,
      name: row.name,
      defaultAgencyId: row.defaultAgencyId,
      defaultAgency: row.defaultAgency?.id ? row.defaultAgency : null,
    };
  }

  async findByName(name: string): Promise<CategoryRow | null> {
    const [row] = await this.databaseService.db
      .select()
      .from(categories)
      .where(eq(categories.name, name))
      .limit(1);
    return row ?? null;
  }

  async create(input: {
    name: string;
    defaultAgencyId: number | null;
  }): Promise<CategoryRow> {
    const [created] = await this.databaseService.db
      .insert(categories)
      .values(input)
      .returning();
    return created;
  }

  async update(
    id: number,
    data: UpdateCategoryData,
  ): Promise<CategoryRow | null> {
    const [updated] = await this.databaseService.db
      .update(categories)
      .set(data)
      .where(eq(categories.id, id))
      .returning();
    return updated ?? null;
  }
}
