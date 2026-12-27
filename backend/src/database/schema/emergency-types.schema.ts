import { sql } from 'drizzle-orm';
import {
  boolean,
  check,
  integer,
  pgTable,
  serial,
  text,
  varchar,
} from 'drizzle-orm/pg-core';
import { categories } from './categories.schema.js';

export const emergencyTypes = pgTable(
  'emergency_types',
  {
    id: serial('id').primaryKey(),
    code: varchar('code', { length: 50 }).notNull().unique(),
    name: varchar('name', { length: 255 }).notNull(),
    categoryId: integer('category_id')
      .notNull()
      .references(() => categories.id, { onDelete: 'restrict' }),
    responseMinutes: integer('response_minutes').notNull(),
    safetyTip: text('safety_tip'),
    isActive: boolean('is_active').notNull().default(true),
  },
  (table) => [
    check(
      'emergency_types_response_minutes_check',
      sql`${table.responseMinutes} > 0`,
    ),
  ],
);

export type EmergencyTypeRow = typeof emergencyTypes.$inferSelect;
export type NewEmergencyTypeRow = typeof emergencyTypes.$inferInsert;
