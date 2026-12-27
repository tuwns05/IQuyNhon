import { sql } from 'drizzle-orm';
import {
  check,
  doublePrecision,
  index,
  integer,
  pgTable,
  serial,
  timestamp,
  unique,
  varchar,
} from 'drizzle-orm/pg-core';
import { emergencyEvents } from './emergency-events.schema.js';
import type { SafetyCheckStatus } from './enums.js';
import { rescueRequests } from './rescue-requests.schema.js';
import { users } from './users.schema.js';

export const safetyChecks = pgTable(
  'safety_checks',
  {
    id: serial('id').primaryKey(),
    eventId: integer('event_id')
      .notNull()
      .references(() => emergencyEvents.id, { onDelete: 'cascade' }),
    userId: integer('user_id')
      .notNull()
      .references(() => users.id, { onDelete: 'cascade' }),
    status: varchar('status', { length: 20 })
      .$type<SafetyCheckStatus>()
      .notNull(),
    lat: doublePrecision('lat'),
    lng: doublePrecision('lng'),
    wardName: varchar('ward_name', { length: 100 }),
    rescueRequestId: integer('rescue_request_id').references(
      () => rescueRequests.id,
      { onDelete: 'set null' },
    ),
    respondedAt: timestamp('responded_at', { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    unique('safety_checks_event_id_user_id_unique').on(
      table.eventId,
      table.userId,
    ),
    check(
      'safety_checks_status_check',
      sql`${table.status} IN ('SAFE', 'NEED_HELP')`,
    ),
    check(
      'safety_checks_lat_check',
      sql`${table.lat} IS NULL OR (${table.lat} >= -90 AND ${table.lat} <= 90)`,
    ),
    check(
      'safety_checks_lng_check',
      sql`${table.lng} IS NULL OR (${table.lng} >= -180 AND ${table.lng} <= 180)`,
    ),
    index('safety_checks_event_id_status_idx').on(table.eventId, table.status),
  ],
);

export type SafetyCheckRow = typeof safetyChecks.$inferSelect;
export type NewSafetyCheckRow = typeof safetyChecks.$inferInsert;
