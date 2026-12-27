import { resolve } from 'node:path';
import dotenv from 'dotenv';
import { drizzle } from 'drizzle-orm/node-postgres';
import { migrate } from 'drizzle-orm/node-postgres/migrator';
import pg from 'pg';

dotenv.config({ quiet: true });

const databaseUrl = process.env.DATABASE_URL?.trim();
if (!databaseUrl) {
  throw new Error('DATABASE_URL is required to run migrations.');
}

const migrationsFolder = resolve(
  import.meta.dirname,
  'migrations',
);

const pool = new pg.Pool({ connectionString: databaseUrl });

try {
  const db = drizzle(pool);
  await migrate(db, { migrationsFolder });
  console.log(`Migrations applied successfully from ${migrationsFolder}`);
} finally {
  await pool.end();
}
