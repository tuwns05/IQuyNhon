import { sql } from 'drizzle-orm';
import {
  boolean,
  check,
  integer,
  pgTable,
  serial,
  timestamp,
  varchar,
} from 'drizzle-orm/pg-core';
import { agencies } from './agencies.schema.js';
import type { UserRole } from './enums.js';

export const users = pgTable(
  'users',
  {
    id: serial('id').primaryKey(),
    fullName: varchar('full_name', { length: 255 }).notNull(),
    phone: varchar('phone', { length: 30 }).unique(),
    email: varchar('email', { length: 255 }).unique(),
    passwordHash: varchar('password_hash', { length: 255 }).notNull(),
    role: varchar('role', { length: 30 })
      .$type<UserRole>()
      .notNull()
      .default('citizen'),
    agencyId: integer('agency_id').references(() => agencies.id, {
      onDelete: 'restrict',
    }),
    managedWard: varchar('managed_ward', { length: 100 }),
    homeWard: varchar('home_ward', { length: 100 }),
    phoneVerifiedAt: timestamp('phone_verified_at', { withTimezone: true }),
    urgentBlockedUntil: timestamp('urgent_blocked_until', {
      withTimezone: true,
    }),
    isActive: boolean('is_active').notNull().default(true),
    fcmToken: varchar('fcm_token', { length: 512 }),
    createdAt: timestamp('created_at', { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    check(
      'users_phone_or_email_check',
      sql`${table.phone} IS NOT NULL OR ${table.email} IS NOT NULL`,
    ),
    check(
      'users_role_check',
      sql`${table.role} IN ('citizen', 'dispatcher', 'agency')`,
    ),
    check(
      'users_agency_role_check',
      sql`${table.role} <> 'agency' OR ${table.agencyId} IS NOT NULL`,
    ),
  ],
);

export type UserRow = typeof users.$inferSelect;
export type NewUserRow = typeof users.$inferInsert;
