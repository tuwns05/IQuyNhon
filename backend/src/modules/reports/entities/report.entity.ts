export {
  REJECT_CODES,
  REPORT_PRIORITIES,
  REPORT_STATUSES,
  REPORT_TYPES,
  type RejectCode,
  type ReportPriority,
  type ReportStatusValue,
  type ReportType,
} from '../../../database/schema/enums.js';

export const URBAN_AGENCY_CODES = [
  'ENV',
  'TRAFFIC',
  'LIGHTING',
  'WATER',
  'GREENERY',
  'URBAN_ORDER',
] as const;

export const DUPLICATE_RADIUS_METERS = 50;

export interface NearbyDuplicateReport {
  id: number;
  title: string;
  address: string;
  status: string;
  distanceMeters: number;
  createdAt: Date;
}

export interface ReportLogItem {
  id: number;
  status: string;
  progressPercent: number | null;
  note: string | null;
  imageUrl: string | null;
  updatedByUserId: number;
  updatedByName: string;
  createdAt: Date;
}

export interface DispatcherReportItem {
  id: number;
  title: string;
  description: string;
  lat: number;
  lng: number;
  address: string;
  wardName: string | null;
  beforeImages: string[];
  afterImages: string[];
  thumbnailUrl: string | null;
  isAnonymous: boolean;
  status: string;
  priority: string;
  progressPercent: number;
  upvoteCount: number;
  rejectCode: string | null;
  rejectReason: string | null;
  reportType: string;
  urgentStatus: string | null;
  categoryId: number;
  categoryName: string | null;
  defaultAgencyId: number | null;
  citizenId: number;
  citizenName: string | null;
  citizenPhone: string | null;
  dispatcherId: number | null;
  assignedAgencyId: number | null;
  assignedAgencyCode: string | null;
  assignedAgencyName: string | null;
  handledByUserId: number | null;
  startedAt: Date | null;
  verifiedAt: Date | null;
  dueDate: Date | null;
  resolvedAt: Date | null;
  createdAt: Date;
  duplicateCount: number;
  duplicateReports: NearbyDuplicateReport[];
}

export interface DispatcherReportDetail extends DispatcherReportItem {
  logs: ReportLogItem[];
  rating: number | null;
  feedbackNote: string | null;
  reopenReason: string | null;
  reopenImages: string[] | null;
  hasUpvoted: boolean;
  handledByName: string | null;
}

export interface UpvoteResponse {
  reportId: number;
  upvoteCount: number;
  hasUpvoted: boolean;
}

export interface MyReportItem extends DispatcherReportItem {
  rating: number | null;
  feedbackNote: string | null;
  reopenReason: string | null;
  reopenImages: string[] | null;
  hasUpvoted: boolean;
  handledByName: string | null;
}

export interface PaginatedMyReportsResponse {
  items: MyReportItem[];
  meta: {
    page: number;
    limit: number;
    total: number;
    totalPages: number;
  };
}

export interface PaginatedReportsResponse {
  items: DispatcherReportItem[];
  meta: {
    page: number;
    limit: number;
    total: number;
    totalPages: number;
  };
}

export interface AgencyPerformanceStat {
  agencyId: number;
  code: string;
  name: string;
  hotline: string | null;
  isActive: boolean;
  totalAssigned: number;
  inProgress: number;
  pendingVerification: number;
  resolved: number;
  closed: number;
  reopened: number;
  overdue: number;
  onTimeCompleted: number;
  onTimeRate: number;
}

export interface DispatcherDashboardResponse {
  summary: {
    total: number;
    pending: number;
    inProgress: number;
    pendingVerification: number;
    resolved: number;
    closed: number;
    reopened: number;
    rejected: number;
    cancelled: number;
    overdue: number;
    urgentPending: number;
    duplicateFlagged: number;
  };
  agencies: AgencyPerformanceStat[];
}
