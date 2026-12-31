import { Injectable } from '@nestjs/common';
import {
  and,
  between,
  count,
  desc,
  eq,
  ilike,
  inArray,
  isNull,
  ne,
  or,
  sql,
  type SQL,
} from 'drizzle-orm';
import { DatabaseService } from '../../database/database.service.js';
import {
  agencies,
  categories,
  reportUpvotes,
  reports,
  users,
  type ReportPriority,
  type ReportStatusValue,
  type ReportType,
  type UrgentStatus,
} from '../../database/schema/index.js';
import type { FeedSortOption } from './dto/feed-query.dto.js';

export interface MapMarkerItem {
  id: number;
  title: string;
  lat: number;
  lng: number;
  address: string;
  wardName: string | null;
  status: ReportStatusValue;
  reportType: ReportType;
  urgentStatus: UrgentStatus | null;
  thumbnailUrl: string | null;
  categoryId: number;
  categoryName: string | null;
  upvoteCount: number;
  createdAt: Date;
}

export interface FeedReportItem extends MapMarkerItem {
  description: string;
  beforeImages: string[];
  afterImages: string[] | null;
  isAnonymous: boolean;
  priority: ReportPriority;
  progressPercent: number;
  hasUpvoted: boolean;
  assignedAgencyId: number | null;
  assignedAgencyName: string | null;
  reporterName: string | null;
  resolvedAt: Date | null;
}

export interface FindFeedReportsParams {
  userId: number;
  visibleStatuses: ReportStatusValue[];
  countStatuses: ReportStatusValue[];
  excludeUnverifiedUrgent?: boolean;
  categoryId?: number;
  wardName?: string;
  reportType?: ReportType;
  search?: string;
  sort: FeedSortOption;
  page: number;
  limit: number;
}

export interface FindMapMarkersParams {
  visibleStatuses: ReportStatusValue[];
  excludeUnverifiedUrgent?: boolean;
  minLat: number;
  minLng: number;
  maxLat: number;
  maxLng: number;
  categoryId?: number;
  reportType?: ReportType;
  limit: number;
}

const urgentFirstOrder = sql`CASE WHEN ${reports.reportType} = 'URGENT' THEN 0 ELSE 1 END`;

const MAP_MARKER_SELECT = {
  id: reports.id,
  title: reports.title,
  lat: reports.lat,
  lng: reports.lng,
  address: reports.address,
  wardName: reports.wardName,
  status: reports.status,
  reportType: reports.reportType,
  urgentStatus: reports.urgentStatus,
  thumbnailUrl: reports.thumbnailUrl,
  categoryId: reports.categoryId,
  categoryName: categories.name,
  upvoteCount: reports.upvoteCount,
  createdAt: reports.createdAt,
};

@Injectable()
export class FeedRepository {
  constructor(private readonly databaseService: DatabaseService) {}

  async findFeedReports(params: FindFeedReportsParams): Promise<{
    items: FeedReportItem[];
    total: number;
    statusCounts: Record<string, number>;
  }> {
    const baseFilters = this.buildFilters(params);
    const statusCounts: Record<string, number> = {};

    if (params.countStatuses.length > 0) {
      const grouped = await this.databaseService.db
        .select({ status: reports.status, total: count() })
        .from(reports)
        .where(
          and(inArray(reports.status, params.countStatuses), ...baseFilters),
        )
        .groupBy(reports.status);
      for (const row of grouped) {
        statusCounts[row.status] = Number(row.total);
      }
    }

    if (params.visibleStatuses.length === 0) {
      return { items: [], total: 0, statusCounts };
    }

    const whereClause = and(
      inArray(reports.status, params.visibleStatuses),
      ...baseFilters,
    );
    const total = await this.countWhere(whereClause);

    const rows = await this.databaseService.db
      .select({
        ...MAP_MARKER_SELECT,
        description: reports.description,
        beforeImages: reports.beforeImages,
        afterImages: reports.afterImages,
        isAnonymous: reports.isAnonymous,
        priority: reports.priority,
        progressPercent: reports.progressPercent,
        assignedAgencyId: reports.assignedAgencyId,
        assignedAgencyName: agencies.name,
        citizenFullName: users.fullName,
        upvotedUserId: reportUpvotes.userId,
        resolvedAt: reports.resolvedAt,
      })
      .from(reports)
      .leftJoin(categories, eq(reports.categoryId, categories.id))
      .leftJoin(agencies, eq(reports.assignedAgencyId, agencies.id))
      .leftJoin(users, eq(reports.citizenId, users.id))
      .leftJoin(
        reportUpvotes,
        and(
          eq(reportUpvotes.reportId, reports.id),
          eq(reportUpvotes.userId, params.userId),
        ),
      )
      .where(whereClause)
      .orderBy(...this.resolveOrderBy(params.sort))
      .limit(params.limit)
      .offset((params.page - 1) * params.limit);

    const items: FeedReportItem[] = rows.map(
      ({ citizenFullName, upvotedUserId, ...rest }) => ({
        ...rest,
        beforeImages: rest.beforeImages ?? [],
        afterImages: rest.afterImages ?? null,
        categoryName: rest.categoryName ?? null,
        assignedAgencyName: rest.assignedAgencyName ?? null,
        hasUpvoted: upvotedUserId !== null,
        reporterName: rest.isAnonymous ? null : (citizenFullName ?? null),
      }),
    );

    return { items, total, statusCounts };
  }

  async findMapMarkers(params: FindMapMarkersParams): Promise<{
    items: MapMarkerItem[];
    totalInBounds: number;
    truncated: boolean;
  }> {
    if (params.visibleStatuses.length === 0) {
      return { items: [], totalInBounds: 0, truncated: false };
    }

    const whereClause = and(
      inArray(reports.status, params.visibleStatuses),
      between(reports.lat, params.minLat, params.maxLat),
      between(reports.lng, params.minLng, params.maxLng),
      ...this.buildFilters(params),
    );
    const totalInBounds = await this.countWhere(whereClause);

    const rows = await this.databaseService.db
      .select(MAP_MARKER_SELECT)
      .from(reports)
      .leftJoin(categories, eq(reports.categoryId, categories.id))
      .where(whereClause)
      .orderBy(urgentFirstOrder, desc(reports.createdAt))
      .limit(params.limit);

    return {
      items: rows.map((r) => ({ ...r, categoryName: r.categoryName ?? null })),
      totalInBounds,
      truncated: totalInBounds > rows.length,
    };
  }

  private async countWhere(whereClause: SQL | undefined): Promise<number> {
    const [row] = await this.databaseService.db
      .select({ total: count() })
      .from(reports)
      .where(whereClause);
    return Number(row?.total ?? 0);
  }

  private buildFilters(params: {
    excludeUnverifiedUrgent?: boolean;
    categoryId?: number;
    wardName?: string;
    reportType?: ReportType;
    search?: string;
  }): SQL[] {
    const filters: SQL[] = [];
    if (params.excludeUnverifiedUrgent) {
      const expr = or(
        ne(reports.reportType, 'URGENT'),
        isNull(reports.urgentStatus),
        ne(reports.urgentStatus, 'UNVERIFIED'),
      );
      if (expr) filters.push(expr);
    }
    if (params.categoryId !== undefined) {
      filters.push(eq(reports.categoryId, params.categoryId));
    }
    if (params.wardName?.trim()) {
      filters.push(eq(reports.wardName, params.wardName.trim()));
    }
    if (params.reportType !== undefined) {
      filters.push(eq(reports.reportType, params.reportType));
    }
    if (params.search?.trim()) {
      const escaped = params.search.trim().replace(/[\\%_]/g, (c) => `\\${c}`);
      const pattern = `%${escaped}%`;
      const expr = or(
        ilike(reports.title, pattern),
        ilike(reports.description, pattern),
        ilike(reports.address, pattern),
        ilike(reports.wardName, pattern),
      );
      if (expr) filters.push(expr);
    }
    return filters;
  }

  private resolveOrderBy(sort: FeedSortOption): SQL[] {
    if (sort === 'most_upvoted') {
      return [desc(reports.upvoteCount), desc(reports.createdAt)];
    }
    if (sort === 'urgent_first') {
      return [urgentFirstOrder, desc(reports.createdAt)];
    }
    return [desc(reports.createdAt)];
  }
}
