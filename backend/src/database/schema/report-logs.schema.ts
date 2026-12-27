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
import type { ReportStatusValue } from './enums.js';
import { reports } from './reports.schema.js';
import { users } from './users.schema.js';

export const reportLogs = pgTable(
  'report_logs',
  {
    id: serial('id').primaryKey(),
    reportId: integer('report_id')
      .notNull()
      .references(() => reports.id, { onDelete: 'cascade' }),
    updatedByUserId: integer('updated_by_user_id')
      .notNull()
      .references(() => users.id, { onDelete: 'restrict' }),
    status: varchar('status', { length: 30 })
      .$type<ReportStatusValue>()
      .notNull(),
    progressPercent: integer('progress_percent'),
    note: text('note'),
    imageUrl: varchar('image_url', { length: 1024 }),
    createdAt: timestamp('created_at', { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    check(
      'report_logs_status_check',
      sql`${table.status} IN ('PENDING', 'IN_PROGRESS', 'PENDING_VERIFICATION', 'RESOLVED', 'CLOSED', 'REOPENED', 'REJECTED', 'CANCELLED')`,
    ),
    check(
      'report_logs_progress_percent_check',
      sql`${table.progressPercent} IS NULL OR (${table.progressPercent} >= 0 AND ${table.progressPercent} <= 100)`,
    ),
    index('report_logs_report_id_created_at_idx').on(
      table.reportId,
      table.createdAt,
    ),
  ],
);

export type ReportLogRow = typeof reportLogs.$inferSelect;
export type NewReportLogRow = typeof reportLogs.$inferInsert;
