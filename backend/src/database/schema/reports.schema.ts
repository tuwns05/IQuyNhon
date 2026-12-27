import { sql } from 'drizzle-orm';
import {
  boolean,
  check,
  doublePrecision,
  index,
  integer,
  jsonb,
  pgTable,
  serial,
  text,
  timestamp,
  varchar,
} from 'drizzle-orm/pg-core';
import { agencies } from './agencies.schema.js';
import { categories } from './categories.schema.js';
import { emergencyEvents } from './emergency-events.schema.js';
import { emergencyTypes } from './emergency-types.schema.js';
import type {
  RejectCode,
  ReportPriority,
  ReportStatusValue,
  ReportType,
  UrgentStatus,
} from './enums.js';
import { users } from './users.schema.js';

export const reports = pgTable(
  'reports',
  {
    id: serial('id').primaryKey(),
    title: varchar('title', { length: 255 }).notNull(),
    description: text('description').notNull(),
    lat: doublePrecision('lat').notNull(),
    lng: doublePrecision('lng').notNull(),
    address: text('address').notNull(),
    wardName: varchar('ward_name', { length: 100 }),
    beforeImages: jsonb('before_images')
      .$type<string[]>()
      .notNull()
      .default(sql`'[]'::jsonb`),
    afterImages: jsonb('after_images').$type<string[]>(),
    thumbnailUrl: varchar('thumbnail_url', { length: 1024 }),
    isAnonymous: boolean('is_anonymous').notNull().default(false),
    status: varchar('status', { length: 30 })
      .$type<ReportStatusValue>()
      .notNull()
      .default('PENDING'),
    priority: varchar('priority', { length: 20 })
      .$type<ReportPriority>()
      .notNull()
      .default('MEDIUM'),
    progressPercent: integer('progress_percent').notNull().default(0),
    upvoteCount: integer('upvote_count').notNull().default(0),
    rejectCode: varchar('reject_code', { length: 30 }).$type<RejectCode>(),
    rejectReason: text('reject_reason'),
    rating: integer('rating'),
    feedbackNote: text('feedback_note'),
    reopenReason: text('reopen_reason'),
    reopenImages: jsonb('reopen_images').$type<string[]>(),
    reportType: varchar('report_type', { length: 20 })
      .$type<ReportType>()
      .notNull()
      .default('NORMAL'),
    urgentStatus: varchar('urgent_status', { length: 20 }).$type<UrgentStatus>(),
    categoryId: integer('category_id')
      .notNull()
      .references(() => categories.id, { onDelete: 'restrict' }),
    emergencyTypeId: integer('emergency_type_id').references(
      () => emergencyTypes.id,
      { onDelete: 'restrict' },
    ),
    emergencyEventId: integer('emergency_event_id').references(
      () => emergencyEvents.id,
      { onDelete: 'set null' },
    ),
    citizenId: integer('citizen_id')
      .notNull()
      .references(() => users.id, { onDelete: 'restrict' }),
    dispatcherId: integer('dispatcher_id').references(() => users.id, {
      onDelete: 'set null',
    }),
    assignedAgencyId: integer('assigned_agency_id').references(
      () => agencies.id,
      { onDelete: 'set null' },
    ),
    handledByUserId: integer('handled_by_user_id').references(() => users.id, {
      onDelete: 'set null',
    }),
    startedAt: timestamp('started_at', { withTimezone: true }),
    verifiedAt: timestamp('verified_at', { withTimezone: true }),
    dueDate: timestamp('due_date', { withTimezone: true }),
    resolvedAt: timestamp('resolved_at', { withTimezone: true }),
    createdAt: timestamp('created_at', { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    check('reports_lat_check', sql`${table.lat} >= -90 AND ${table.lat} <= 90`),
    check(
      'reports_lng_check',
      sql`${table.lng} >= -180 AND ${table.lng} <= 180`,
    ),
    check(
      'reports_status_check',
      sql`${table.status} IN ('PENDING', 'IN_PROGRESS', 'PENDING_VERIFICATION', 'RESOLVED', 'CLOSED', 'REOPENED', 'REJECTED', 'CANCELLED')`,
    ),
    check(
      'reports_priority_check',
      sql`${table.priority} IN ('LOW', 'MEDIUM', 'HIGH')`,
    ),
    check(
      'reports_progress_percent_check',
      sql`${table.progressPercent} >= 0 AND ${table.progressPercent} <= 100`,
    ),
    check('reports_upvote_count_check', sql`${table.upvoteCount} >= 0`),
    check(
      'reports_reject_code_check',
      sql`${table.rejectCode} IS NULL OR ${table.rejectCode} IN ('SPAM', 'DUPLICATE', 'FALSE_INFO', 'NO_EVIDENCE')`,
    ),
    check(
      'reports_rating_check',
      sql`${table.rating} IS NULL OR (${table.rating} >= 1 AND ${table.rating} <= 5)`,
    ),
    check(
      'reports_report_type_check',
      sql`${table.reportType} IN ('NORMAL', 'URGENT')`,
    ),
    check(
      'reports_urgent_consistency_check',
      sql`(${table.reportType} = 'URGENT' AND ${table.urgentStatus} IN ('UNVERIFIED', 'CONFIRMED') AND ${table.emergencyTypeId} IS NOT NULL) OR (${table.reportType} = 'NORMAL' AND (${table.urgentStatus} IS NULL OR ${table.urgentStatus} = 'DOWNGRADED'))`,
    ),
    index('reports_status_report_type_idx').on(table.status, table.reportType),
    index('reports_lat_lng_idx').on(table.lat, table.lng),
    index('reports_citizen_id_idx').on(table.citizenId),
    index('reports_assigned_agency_id_idx').on(table.assignedAgencyId),
  ],
);

export type ReportRow = typeof reports.$inferSelect;
export type NewReportRow = typeof reports.$inferInsert;
