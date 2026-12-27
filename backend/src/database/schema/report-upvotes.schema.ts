import {
  index,
  integer,
  pgTable,
  primaryKey,
  timestamp,
} from 'drizzle-orm/pg-core';
import { reports } from './reports.schema.js';
import { users } from './users.schema.js';

export const reportUpvotes = pgTable(
  'report_upvotes',
  {
    reportId: integer('report_id')
      .notNull()
      .references(() => reports.id, { onDelete: 'cascade' }),
    userId: integer('user_id')
      .notNull()
      .references(() => users.id, { onDelete: 'cascade' }),
    createdAt: timestamp('created_at', { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    primaryKey({
      name: 'report_upvotes_pk',
      columns: [table.reportId, table.userId],
    }),
    index('report_upvotes_user_id_idx').on(table.userId),
  ],
);

export type ReportUpvoteRow = typeof reportUpvotes.$inferSelect;
export type NewReportUpvoteRow = typeof reportUpvotes.$inferInsert;
