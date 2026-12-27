import { relations } from 'drizzle-orm';
import { agencies } from './agencies.schema.js';
import { categories } from './categories.schema.js';
import { emergencyEvents } from './emergency-events.schema.js';
import { emergencyTypes } from './emergency-types.schema.js';
import { refreshTokens } from './refresh-tokens.schema.js';
import { reportLogs } from './report-logs.schema.js';
import { reportUpvotes } from './report-upvotes.schema.js';
import { reports } from './reports.schema.js';
import { rescueLogs } from './rescue-logs.schema.js';
import { rescueRequests } from './rescue-requests.schema.js';
import { safetyChecks } from './safety-checks.schema.js';
import { users } from './users.schema.js';

export const agenciesRelations = relations(agencies, ({ many }) => ({
  users: many(users),
  categories: many(categories),
  assignedReports: many(reports),
  assignedRescueRequests: many(rescueRequests),
}));

export const usersRelations = relations(users, ({ one, many }) => ({
  agency: one(agencies, {
    fields: [users.agencyId],
    references: [agencies.id],
  }),
  citizenReports: many(reports, { relationName: 'reportCitizen' }),
  dispatchedReports: many(reports, { relationName: 'reportDispatcher' }),
  handledReports: many(reports, { relationName: 'reportHandler' }),
  reportLogs: many(reportLogs),
  reportUpvotes: many(reportUpvotes),
  createdEmergencyEvents: many(emergencyEvents),
  citizenRescueRequests: many(rescueRequests, {
    relationName: 'rescueCitizen',
  }),
  handledRescueRequests: many(rescueRequests, {
    relationName: 'rescueHandler',
  }),
  rescueLogs: many(rescueLogs),
  safetyChecks: many(safetyChecks),
  refreshTokens: many(refreshTokens),
}));

export const categoriesRelations = relations(categories, ({ one, many }) => ({
  defaultAgency: one(agencies, {
    fields: [categories.defaultAgencyId],
    references: [agencies.id],
  }),
  reports: many(reports),
  emergencyTypes: many(emergencyTypes),
}));

export const emergencyTypesRelations = relations(
  emergencyTypes,
  ({ one, many }) => ({
    category: one(categories, {
      fields: [emergencyTypes.categoryId],
      references: [categories.id],
    }),
    reports: many(reports),
  }),
);

export const emergencyEventsRelations = relations(
  emergencyEvents,
  ({ one, many }) => ({
    createdByUser: one(users, {
      fields: [emergencyEvents.createdByUserId],
      references: [users.id],
    }),
    reports: many(reports),
    rescueRequests: many(rescueRequests),
    safetyChecks: many(safetyChecks),
  }),
);

export const reportsRelations = relations(reports, ({ one, many }) => ({
  category: one(categories, {
    fields: [reports.categoryId],
    references: [categories.id],
  }),
  emergencyType: one(emergencyTypes, {
    fields: [reports.emergencyTypeId],
    references: [emergencyTypes.id],
  }),
  emergencyEvent: one(emergencyEvents, {
    fields: [reports.emergencyEventId],
    references: [emergencyEvents.id],
  }),
  citizen: one(users, {
    fields: [reports.citizenId],
    references: [users.id],
    relationName: 'reportCitizen',
  }),
  dispatcher: one(users, {
    fields: [reports.dispatcherId],
    references: [users.id],
    relationName: 'reportDispatcher',
  }),
  assignedAgency: one(agencies, {
    fields: [reports.assignedAgencyId],
    references: [agencies.id],
  }),
  handledByUser: one(users, {
    fields: [reports.handledByUserId],
    references: [users.id],
    relationName: 'reportHandler',
  }),
  logs: many(reportLogs),
  upvotes: many(reportUpvotes),
}));

export const reportLogsRelations = relations(reportLogs, ({ one }) => ({
  report: one(reports, {
    fields: [reportLogs.reportId],
    references: [reports.id],
  }),
  updatedByUser: one(users, {
    fields: [reportLogs.updatedByUserId],
    references: [users.id],
  }),
}));

export const reportUpvotesRelations = relations(reportUpvotes, ({ one }) => ({
  report: one(reports, {
    fields: [reportUpvotes.reportId],
    references: [reports.id],
  }),
  user: one(users, {
    fields: [reportUpvotes.userId],
    references: [users.id],
  }),
}));

export const rescueRequestsRelations = relations(
  rescueRequests,
  ({ one, many }) => ({
    event: one(emergencyEvents, {
      fields: [rescueRequests.eventId],
      references: [emergencyEvents.id],
    }),
    citizen: one(users, {
      fields: [rescueRequests.citizenId],
      references: [users.id],
      relationName: 'rescueCitizen',
    }),
    assignedAgency: one(agencies, {
      fields: [rescueRequests.assignedAgencyId],
      references: [agencies.id],
    }),
    handledByUser: one(users, {
      fields: [rescueRequests.handledByUserId],
      references: [users.id],
      relationName: 'rescueHandler',
    }),
    logs: many(rescueLogs),
    safetyChecks: many(safetyChecks),
  }),
);

export const rescueLogsRelations = relations(rescueLogs, ({ one }) => ({
  rescueRequest: one(rescueRequests, {
    fields: [rescueLogs.rescueRequestId],
    references: [rescueRequests.id],
  }),
  updatedByUser: one(users, {
    fields: [rescueLogs.updatedByUserId],
    references: [users.id],
  }),
}));

export const refreshTokensRelations = relations(refreshTokens, ({ one }) => ({
  user: one(users, {
    fields: [refreshTokens.userId],
    references: [users.id],
  }),
}));

export const safetyChecksRelations = relations(safetyChecks, ({ one }) => ({
  event: one(emergencyEvents, {
    fields: [safetyChecks.eventId],
    references: [emergencyEvents.id],
  }),
  user: one(users, {
    fields: [safetyChecks.userId],
    references: [users.id],
  }),
  rescueRequest: one(rescueRequests, {
    fields: [safetyChecks.rescueRequestId],
    references: [rescueRequests.id],
  }),
}));
