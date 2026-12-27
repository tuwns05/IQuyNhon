export const AGENCY_CODES = [
  'ENV',
  'TRAFFIC',
  'LIGHTING',
  'WATER',
  'GREENERY',
  'URBAN_ORDER',
  'RESCUE',
] as const;
export type AgencyCode = (typeof AGENCY_CODES)[number];

export const USER_ROLES = ['citizen', 'dispatcher', 'agency'] as const;
export type UserRole = (typeof USER_ROLES)[number];

export const REPORT_STATUSES = [
  'PENDING',
  'IN_PROGRESS',
  'PENDING_VERIFICATION',
  'RESOLVED',
  'CLOSED',
  'REOPENED',
  'REJECTED',
  'CANCELLED',
] as const;
export type ReportStatusValue = (typeof REPORT_STATUSES)[number];

export const REPORT_PRIORITIES = ['LOW', 'MEDIUM', 'HIGH'] as const;
export type ReportPriority = (typeof REPORT_PRIORITIES)[number];

export const REPORT_TYPES = ['NORMAL', 'URGENT'] as const;
export type ReportType = (typeof REPORT_TYPES)[number];

export const URGENT_STATUSES = [
  'UNVERIFIED',
  'CONFIRMED',
  'DOWNGRADED',
] as const;
export type UrgentStatus = (typeof URGENT_STATUSES)[number];

export const REJECT_CODES = [
  'SPAM',
  'DUPLICATE',
  'FALSE_INFO',
  'NO_EVIDENCE',
] as const;
export type RejectCode = (typeof REJECT_CODES)[number];

export const EMERGENCY_EVENT_TYPES = ['STORM', 'FLOOD', 'OTHER'] as const;
export type EmergencyEventType = (typeof EMERGENCY_EVENT_TYPES)[number];

export const RESCUE_WATER_LEVELS = [
  'KNEE',
  'WAIST',
  'CHEST',
  'ROOF',
] as const;
export type RescueWaterLevel = (typeof RESCUE_WATER_LEVELS)[number];

export const RESCUE_NEED_TYPES = [
  'EVACUATE',
  'MEDICAL',
  'SUPPLIES',
  'OTHER',
] as const;
export type RescueNeedType = (typeof RESCUE_NEED_TYPES)[number];

export const RESCUE_STATUSES = [
  'NEW',
  'VERIFIED',
  'ASSIGNED',
  'SAFE',
  'CANCELLED',
] as const;
export type RescueStatus = (typeof RESCUE_STATUSES)[number];

export const SAFETY_CHECK_STATUSES = ['SAFE', 'NEED_HELP'] as const;
export type SafetyCheckStatus = (typeof SAFETY_CHECK_STATUSES)[number];
