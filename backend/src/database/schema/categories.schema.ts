import { integer, pgTable, serial, varchar } from 'drizzle-orm/pg-core';
import { agencies } from './agencies.schema.js';

export const categories = pgTable('categories', {
  id: serial('id').primaryKey(),
  name: varchar('name', { length: 255 }).notNull().unique(),
  defaultAgencyId: integer('default_agency_id').references(() => agencies.id, {
    onDelete: 'set null',
  }),
});

export type CategoryRow = typeof categories.$inferSelect;
export type NewCategoryRow = typeof categories.$inferInsert;
