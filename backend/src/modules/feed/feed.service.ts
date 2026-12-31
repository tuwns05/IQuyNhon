import { BadRequestException, Injectable } from '@nestjs/common';
import type { AuthUser } from '../../common/types/auth-user.interface.js';
import {
  REPORT_STATUSES,
  type ReportStatusValue,
  type UserRole,
} from '../../database/schema/enums.js';
import type {
  ListFeedMapQueryDto,
  ListFeedReportsQueryDto,
} from './dto/feed-query.dto.js';
import {
  FeedRepository,
  type FeedReportItem,
  type MapMarkerItem,
} from './feed.repository.js';

export const PUBLIC_FEED_STATUSES: readonly ReportStatusValue[] = [
  'IN_PROGRESS',
  'PENDING_VERIFICATION',
  'RESOLVED',
  'CLOSED',
  'REOPENED',
] as const;

const PUBLIC_FEED_STATUS_SET = new Set<ReportStatusValue>(PUBLIC_FEED_STATUSES);

export function resolveVisibleStatuses(
  role: UserRole,
  requestedStatus?: ReportStatusValue,
): ReportStatusValue[] {
  if (role === 'dispatcher') {
    return requestedStatus ? [requestedStatus] : [...REPORT_STATUSES];
  }
  if (requestedStatus) {
    return PUBLIC_FEED_STATUS_SET.has(requestedStatus) ? [requestedStatus] : [];
  }
  return [...PUBLIC_FEED_STATUSES];
}

export interface FeedReportsResponse {
  items: FeedReportItem[];
  meta: { page: number; limit: number; total: number; totalPages: number };
  statusCounts: Record<string, number>;
}

export interface FeedMapResponse {
  items: MapMarkerItem[];
  totalInBounds: number;
  truncated: boolean;
}

@Injectable()
export class FeedService {
  constructor(private readonly feedRepository: FeedRepository) {}

  async listReports(
    user: AuthUser,
    query: ListFeedReportsQueryDto,
  ): Promise<FeedReportsResponse> {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const { items, total, statusCounts } =
      await this.feedRepository.findFeedReports({
        userId: user.id,
        visibleStatuses: resolveVisibleStatuses(user.role, query.status),
        countStatuses: resolveVisibleStatuses(user.role),
        excludeUnverifiedUrgent: user.role !== 'dispatcher',
        categoryId: query.categoryId,
        wardName: query.wardName,
        reportType: query.reportType,
        search: query.search,
        sort: query.sort ?? 'newest',
        page,
        limit,
      });

    return {
      items,
      meta: {
        page,
        limit,
        total,
        totalPages: total === 0 ? 0 : Math.ceil(total / limit),
      },
      statusCounts,
    };
  }

  async listMapMarkers(
    user: AuthUser,
    query: ListFeedMapQueryDto,
  ): Promise<FeedMapResponse> {
    if (query.minLat >= query.maxLat || query.minLng >= query.maxLng) {
      throw new BadRequestException(
        'Invalid bounding box: minLat must be less than maxLat and minLng must be less than maxLng.',
      );
    }

    const visibleStatuses = resolveVisibleStatuses(user.role, query.status);
    if (visibleStatuses.length === 0) {
      return { items: [], totalInBounds: 0, truncated: false };
    }

    return this.feedRepository.findMapMarkers({
      visibleStatuses,
      excludeUnverifiedUrgent: user.role !== 'dispatcher',
      minLat: query.minLat,
      minLng: query.minLng,
      maxLat: query.maxLat,
      maxLng: query.maxLng,
      categoryId: query.categoryId,
      reportType: query.reportType,
      limit: query.limit ?? 200,
    });
  }
}
