import { sql } from 'drizzle-orm';
import {
  check,
  index,
  integer,
  jsonb,
  pgTable,
  serial,
  timestamp,
  varchar,
} from 'drizzle-orm/pg-core';
import type { EmergencyEventType } from './enums.js';
import { users } from './users.schema.js';

export const emergencyEvents = pgTable(
  'emergency_events',
  {
    id: serial('id').primaryKey(),
    name: varchar('name', { length: 255 }).notNull(),
    eventType: varchar('event_type', { length: 30 })
      .$type<EmergencyEventType>()
      .notNull(),
    affectedWards: jsonb('affected_wards').$type<string[]>().notNull(),
    startsAt: timestamp('starts_at', { withTimezone: true }).notNull(),
    endsAt: timestamp('ends_at', { withTimezone: true }),
    createdByUserId: integer('created_by_user_id')
      .notNull()
      .references(() => users.id, { onDelete: 'restrict' }),
  },
  (table) => [
    check(
      'emergency_events_event_type_check',
      sql`${table.eventType} IN ('STORM', 'FLOOD', 'OTHER')`,
    ),
    check(
      'emergency_events_time_range_check',
      sql`${table.endsAt} IS NULL OR ${table.endsAt} >= ${table.startsAt}`,
    ),
    index('emergency_events_ends_at_idx').on(table.endsAt),
  ],
);

export type EmergencyEventRow = typeof emergencyEvents.$inferSelect;
export type NewEmergencyEventRow = typeof emergencyEvents.$inferInsert;
