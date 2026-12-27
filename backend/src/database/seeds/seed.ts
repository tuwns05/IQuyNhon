import bcrypt from 'bcryptjs';
import dotenv from 'dotenv';
import { drizzle } from 'drizzle-orm/node-postgres';
import pg from 'pg';
import * as schema from '../schema/index.js';
import {
  DEFAULT_SEED_PASSWORD,
  SEED_AGENCIES,
  SEED_CATEGORIES,
  buildSeedEmergencyTypeRecords,
  buildSeedUserRecords,
} from './seed-data.js';

dotenv.config({ quiet: true });

const databaseUrl = process.env.DATABASE_URL?.trim();
if (!databaseUrl) {
  throw new Error('DATABASE_URL is required to run seeds.');
}

const pool = new pg.Pool({ connectionString: databaseUrl });

try {
  const db = drizzle(pool, { schema });

  await db
    .insert(schema.agencies)
    .values([...SEED_AGENCIES])
    .onConflictDoNothing({ target: schema.agencies.code });

  const existingAgencies = await db
    .select({ id: schema.agencies.id, code: schema.agencies.code })
    .from(schema.agencies);
  const agencyIdByCode = new Map<string, number>(
    existingAgencies.map((row) => [row.code, row.id]),
  );

  const categoryRows = SEED_CATEGORIES.map((category) => ({
    name: category.name,
    defaultAgencyId:
      category.defaultAgencyCode === null
        ? null
        : (agencyIdByCode.get(category.defaultAgencyCode) ?? null),
  }));

  await db
    .insert(schema.categories)
    .values(categoryRows)
    .onConflictDoNothing({ target: schema.categories.name });

  const existingCategories = await db
    .select({ id: schema.categories.id, name: schema.categories.name })
    .from(schema.categories);
  const categoryIdByName = new Map<string, number>(
    existingCategories.map((row) => [row.name, row.id]),
  );

  const emergencyTypeRows = buildSeedEmergencyTypeRecords(categoryIdByName);
  await db
    .insert(schema.emergencyTypes)
    .values(emergencyTypeRows)
    .onConflictDoNothing({ target: schema.emergencyTypes.code });

  const passwordHash = await bcrypt.hash(DEFAULT_SEED_PASSWORD, 10);
  const userRows = buildSeedUserRecords(passwordHash, agencyIdByCode);

  for (const userRow of userRows) {
    await db
      .insert(schema.users)
      .values(userRow)
      .onConflictDoNothing();
  }

  console.log(
    `Seed completed: ${SEED_AGENCIES.length} agencies, ${SEED_CATEGORIES.length} categories, ${emergencyTypeRows.length} emergency types, ${userRows.length} users ensured.`,
  );
} finally {
  await pool.end();
}
