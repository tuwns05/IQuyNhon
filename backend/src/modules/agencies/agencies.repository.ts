import { Injectable } from '@nestjs/common';
import { asc, eq } from 'drizzle-orm';
import { DatabaseService } from '../../database/database.service.js';
import { agencies, type AgencyRow } from '../../database/schema/index.js';

export interface UpdateAgencyData {
  name?: string;
  hotline?: string | null;
  isActive?: boolean;
}

@Injectable()
export class AgenciesRepository {
  constructor(private readonly databaseService: DatabaseService) {}

  findActive(): Promise<AgencyRow[]> {
    return this.databaseService.db
      .select()
      .from(agencies)
      .where(eq(agencies.isActive, true))
      .orderBy(asc(agencies.id));
  }

  findAll(isActive?: boolean): Promise<AgencyRow[]> {
    const query = this.databaseService.db.select().from(agencies);
    if (isActive !== undefined) {
      return query.where(eq(agencies.isActive, isActive)).orderBy(asc(agencies.id));
    }
    return query.orderBy(asc(agencies.id));
  }

  async findById(id: number): Promise<AgencyRow | null> {
    const [row] = await this.databaseService.db
      .select()
      .from(agencies)
      .where(eq(agencies.id, id))
      .limit(1);
    return row ?? null;
  }

  async update(id: number, data: UpdateAgencyData): Promise<AgencyRow | null> {
    const [updated] = await this.databaseService.db
      .update(agencies)
      .set(data)
      .where(eq(agencies.id, id))
      .returning();
    return updated ?? null;
  }
}
