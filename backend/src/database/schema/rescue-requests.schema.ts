import { sql } from 'drizzle-orm';
import {
  boolean,
  check,
  doublePrecision,
  index,
  integer,
  pgTable,
  serial,
  text,
  timestamp,
  varchar,
} from 'drizzle-orm/pg-core';
import { agencies } from './agencies.schema.js';
import { emergencyEvents } from './emergency-events.schema.js';
import type {
  RescueNeedType,
  RescueStatus,
  RescueWaterLevel,
} from './enums.js';
import { users } from './users.schema.js';

export const rescueRequests = pgTable(
  'rescue_requests',
  {
    id: serial('id').primaryKey(),
    eventId: integer('event_id')
      .notNull()
      .references(() => emergencyEvents.id, { onDelete: 'restrict' }),
    citizenId: integer('citizen_id')
      .notNull()
      .references(() => users.id, { onDelete: 'restrict' }),
    contactPhone: varchar('contact_phone', { length: 30 }).notNull(),
    lat: doublePrecision('lat').notNull(),
    lng: doublePrecision('lng').notNull(),
    address: text('address'),
    peopleCount: integer('people_count').notNull().default(1),
    hasVulnerable: boolean('has_vulnerable').notNull().default(false),
    hasInjured: boolean('has_injured').notNull().default(false),
    waterLevel: varchar('water_level', { length: 20 }).$type<RescueWaterLevel>(),
    needType: varchar('need_type', { length: 30 })
      .$type<RescueNeedType>()
      .notNull(),
    note: text('note'),
    imageUrl: varchar('image_url', { length: 1024 }),
    status: varchar('status', { length: 30 })
      .$type<RescueStatus>()
      .notNull()
      .default('NEW'),
    assignedAgencyId: integer('assigned_agency_id').references(
      () => agencies.id,
      { onDelete: 'set null' },
    ),
    handledByUserId: integer('handled_by_user_id').references(() => users.id, {
      onDelete: 'set null',
    }),
    createdAt: timestamp('created_at', { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp('updated_at', { withTimezone: true })
      .notNull()
      .defaultNow(),
    resolvedAt: timestamp('resolved_at', { withTimezone: true }),
  },
  (table) => [
    check(
      'rescue_requests_lat_check',
      sql`${table.lat} >= -90 AND ${table.lat} <= 90`,
    ),
    check(
      'rescue_requests_lng_check',
      sql`${table.lng} >= -180 AND ${table.lng} <= 180`,
    ),
    check('rescue_requests_people_count_check', sql`${table.peopleCount} > 0`),
    check(
      'rescue_requests_water_level_check',
      sql`${table.waterLevel} IS NULL OR ${table.waterLevel} IN ('KNEE', 'WAIST', 'CHEST', 'ROOF')`,
    ),
    check(
      'rescue_requests_need_type_check',
      sql`${table.needType} IN ('EVACUATE', 'MEDICAL', 'SUPPLIES', 'OTHER')`,
    ),
    check(
      'rescue_requests_other_note_check',
      sql`${table.needType} <> 'OTHER' OR (${table.note} IS NOT NULL AND length(trim(${table.note})) > 0)`,
    ),
    check(
      'rescue_requests_status_check',
      sql`${table.status} IN ('NEW', 'VERIFIED', 'ASSIGNED', 'SAFE', 'CANCELLED')`,
    ),
    index('rescue_requests_event_id_status_idx').on(table.eventId, table.status),
    index('rescue_requests_lat_lng_idx').on(table.lat, table.lng),
    index('rescue_requests_citizen_id_idx').on(table.citizenId),
  ],
);

export type RescueRequestRow = typeof rescueRequests.$inferSelect;
export type NewRescueRequestRow = typeof rescueRequests.$inferInsert;
