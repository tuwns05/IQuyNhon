import { sql } from 'drizzle-orm';
import {
  check,
  index,
  integer,
  pgTable,
  serial,
  text,
  timestamp,
  varchar,
} from 'drizzle-orm/pg-core';
import type { RescueStatus } from './enums.js';
import { rescueRequests } from './rescue-requests.schema.js';
import { users } from './users.schema.js';

export const rescueLogs = pgTable(
  'rescue_logs',
  {
    id: serial('id').primaryKey(),
    rescueRequestId: integer('rescue_request_id')
      .notNull()
      .references(() => rescueRequests.id, { onDelete: 'cascade' }),
    updatedByUserId: integer('updated_by_user_id')
      .notNull()
      .references(() => users.id, { onDelete: 'restrict' }),
    status: varchar('status', { length: 30 }).$type<RescueStatus>().notNull(),
    note: text('note'),
    createdAt: timestamp('created_at', { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    check(
      'rescue_logs_status_check',
      sql`${table.status} IN ('NEW', 'VERIFIED', 'ASSIGNED', 'SAFE', 'CANCELLED')`,
    ),
    index('rescue_logs_rescue_request_id_created_at_idx').on(
      table.rescueRequestId,
      table.createdAt,
    ),
  ],
);

export type RescueLogRow = typeof rescueLogs.$inferSelect;
export type NewRescueLogRow = typeof rescueLogs.$inferInsert;
