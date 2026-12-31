import { Injectable } from '@nestjs/common';
import {
  and,
  asc,
  desc,
  eq,
  ilike,
  inArray,
  ne,
  or,
  sql,
  type SQL,
} from 'drizzle-orm';
import { alias } from 'drizzle-orm/pg-core';
import { DatabaseService } from '../../database/database.service.js';
import {
  agencies,
  categories,
  reportLogs,
  reportUpvotes,
  reports,
  users,
  type AgencyRow,
  type RejectCode,
  type ReportPriority,
  type ReportRow,
  type ReportStatusValue,
  type ReportType,
} from '../../database/schema/index.js';
import {
  URBAN_AGENCY_CODES,
  type ReportLogItem,
  type UpvoteResponse,
} from './entities/report.entity.js';

const handlerUsers = alias(users, 'handler_users');

export interface JoinedReportRow {
  report: ReportRow;
  categoryName: string | null;
  defaultAgencyId: number | null;
  citizenName: string | null;
  citizenPhone: string | null;
  assignedAgencyCode: string | null;
  assignedAgencyName: string | null;
  handledByName: string | null;
}

export interface MyReportJoinedRow extends JoinedReportRow {
  hasUpvoted: boolean;
}

export interface FindMyReportsFilter {
  citizenId: number;
  status?: ReportStatusValue;
  page: number;
  limit: number;
}

export interface CreateReportData {
  citizenId: number;
  title: string;
  description: string;
  lat: number;
  lng: number;
  address: string;
  wardName: string;
  categoryId: number;
  beforeImages: string[];
  thumbnailUrl: string | null;
  isAnonymous: boolean;
}

export interface UpdateReportPatch {
  title?: string;
  description?: string;
  lat?: number;
  lng?: number;
  address?: string;
  wardName?: string;
  categoryId?: number;
  beforeImages?: string[];
  thumbnailUrl?: string | null;
  isAnonymous?: boolean;
}

export interface UpdateReportData {
  userId: number;
  patch: UpdateReportPatch;
}

export interface CancelReportData {
  userId: number;
  note?: string;
}

export interface RateReportData {
  userId: number;
  rating: number;
  feedbackNote: string | null;
  nextStatus: 'CLOSED' | 'REOPENED';
}

export interface ReopenReportData {
  userId: number;
  reopenReason: string;
  reopenImages: string[] | null;
}

export interface FindReportsFilter {
  status?: ReportStatusValue;
  priority?: ReportPriority;
  reportType?: ReportType;
  categoryId?: number;
  agencyId?: number;
  wardName?: string;
  search?: string;
  page: number;
  limit: number;
}

export interface GeoCandidateRow {
  id: number;
  title: string;
  address: string;
  status: string;
  lat: number;
  lng: number;
  createdAt: Date;
}

export interface ApproveReportUpdate {
  dispatcherId: number;
  assignedAgencyId: number;
  priority: ReportPriority;
  dueDate: Date;
  note?: string;
}

export interface RejectReportUpdate {
  dispatcherId: number;
  rejectCode: RejectCode;
  rejectReason?: string | null;
}

export interface VerifyReportUpdate {
  dispatcherId: number;
  approved: boolean;
  note?: string | null;
}

@Injectable()
export class ReportsRepository {
  constructor(private readonly databaseService: DatabaseService) {}

  async findManyPaginated(
    filter: FindReportsFilter,
  ): Promise<{ items: JoinedReportRow[]; total: number }> {
    const conditions: SQL[] = [];

    if (filter.status) {
      conditions.push(eq(reports.status, filter.status));
    }
    if (filter.priority) {
      conditions.push(eq(reports.priority, filter.priority));
    }
    if (filter.reportType) {
      conditions.push(eq(reports.reportType, filter.reportType));
    }
    if (filter.categoryId) {
      conditions.push(eq(reports.categoryId, filter.categoryId));
    }
    if (filter.agencyId) {
      conditions.push(eq(reports.assignedAgencyId, filter.agencyId));
    }
    if (filter.wardName) {
      conditions.push(eq(reports.wardName, filter.wardName));
    }
    if (filter.search) {
      const pattern = `%${filter.search}%`;
      const searchCond = or(
        ilike(reports.title, pattern),
        ilike(reports.description, pattern),
        ilike(reports.address, pattern),
      );
      if (searchCond) {
        conditions.push(searchCond);
      }
    }

    const whereClause = conditions.length > 0 ? and(...conditions) : undefined;
    const offset = (filter.page - 1) * filter.limit;

    const [countResult] = await this.databaseService.db
      .select({ total: sql<number>`count(*)::int` })
      .from(reports)
      .where(whereClause);

    const rows = await this.databaseService.db
      .select({
        report: reports,
        categoryName: categories.name,
        defaultAgencyId: categories.defaultAgencyId,
        citizenName: users.fullName,
        citizenPhone: users.phone,
        assignedAgencyCode: agencies.code,
        assignedAgencyName: agencies.name,
        handledByName: handlerUsers.fullName,
      })
      .from(reports)
      .leftJoin(categories, eq(reports.categoryId, categories.id))
      .leftJoin(users, eq(reports.citizenId, users.id))
      .leftJoin(handlerUsers, eq(reports.handledByUserId, handlerUsers.id))
      .leftJoin(agencies, eq(reports.assignedAgencyId, agencies.id))
      .where(whereClause)
      .orderBy(desc(reports.reportType), desc(reports.createdAt), desc(reports.id))
      .limit(filter.limit)
      .offset(offset);

    return {
      items: rows,
      total: countResult?.total ?? 0,
    };
  }

  async findMyReportsPaginated(
    filter: FindMyReportsFilter,
  ): Promise<{ items: MyReportJoinedRow[]; total: number }> {
    const conditions: SQL[] = [eq(reports.citizenId, filter.citizenId)];
    if (filter.status) {
      conditions.push(eq(reports.status, filter.status));
    }

    const whereClause = and(...conditions);
    const offset = (filter.page - 1) * filter.limit;

    const [countResult] = await this.databaseService.db
      .select({ total: sql<number>`count(*)::int` })
      .from(reports)
      .where(whereClause);

    const rows = await this.databaseService.db
      .select({
        report: reports,
        categoryName: categories.name,
        defaultAgencyId: categories.defaultAgencyId,
        citizenName: users.fullName,
        citizenPhone: users.phone,
        assignedAgencyCode: agencies.code,
        assignedAgencyName: agencies.name,
        handledByName: handlerUsers.fullName,
        upvotedUserId: reportUpvotes.userId,
      })
      .from(reports)
      .leftJoin(categories, eq(reports.categoryId, categories.id))
      .leftJoin(users, eq(reports.citizenId, users.id))
      .leftJoin(handlerUsers, eq(reports.handledByUserId, handlerUsers.id))
      .leftJoin(agencies, eq(reports.assignedAgencyId, agencies.id))
      .leftJoin(
        reportUpvotes,
        and(
          eq(reportUpvotes.reportId, reports.id),
          eq(reportUpvotes.userId, filter.citizenId),
        ),
      )
      .where(whereClause)
      .orderBy(desc(reports.createdAt), desc(reports.id))
      .limit(filter.limit)
      .offset(offset);

    return {
      items: rows.map(({ upvotedUserId, ...rest }) => ({
        ...rest,
        hasUpvoted: upvotedUserId !== null,
      })),
      total: countResult?.total ?? 0,
    };
  }

  async findByIdWithRelations(id: number): Promise<JoinedReportRow | null> {
    const [row] = await this.databaseService.db
      .select({
        report: reports,
        categoryName: categories.name,
        defaultAgencyId: categories.defaultAgencyId,
        citizenName: users.fullName,
        citizenPhone: users.phone,
        assignedAgencyCode: agencies.code,
        assignedAgencyName: agencies.name,
        handledByName: handlerUsers.fullName,
      })
      .from(reports)
      .leftJoin(categories, eq(reports.categoryId, categories.id))
      .leftJoin(users, eq(reports.citizenId, users.id))
      .leftJoin(handlerUsers, eq(reports.handledByUserId, handlerUsers.id))
      .leftJoin(agencies, eq(reports.assignedAgencyId, agencies.id))
      .where(eq(reports.id, id))
      .limit(1);

    return row ?? null;
  }

  async hasUserUpvoted(reportId: number, userId: number): Promise<boolean> {
    const [row] = await this.databaseService.db
      .select({ userId: reportUpvotes.userId })
      .from(reportUpvotes)
      .where(
        and(
          eq(reportUpvotes.reportId, reportId),
          eq(reportUpvotes.userId, userId),
        ),
      )
      .limit(1);

    return Boolean(row);
  }

  async findLogsByReportId(reportId: number): Promise<ReportLogItem[]> {
    const rows = await this.databaseService.db
      .select({
        id: reportLogs.id,
        status: reportLogs.status,
        progressPercent: reportLogs.progressPercent,
        note: reportLogs.note,
        imageUrl: reportLogs.imageUrl,
        updatedByUserId: reportLogs.updatedByUserId,
        updatedByName: users.fullName,
        createdAt: reportLogs.createdAt,
      })
      .from(reportLogs)
      .innerJoin(users, eq(reportLogs.updatedByUserId, users.id))
      .where(eq(reportLogs.reportId, reportId))
      .orderBy(desc(reportLogs.createdAt), desc(reportLogs.id));

    return rows;
  }

  async findActiveGeoCandidates(excludeIds?: number[]): Promise<GeoCandidateRow[]> {
    const conditions: SQL[] = [
      ne(reports.status, 'CANCELLED'),
      ne(reports.status, 'REJECTED'),
    ];
    if (excludeIds && excludeIds.length > 0) {
      // keep query simple; caller filters self id
    }
    return this.databaseService.db
      .select({
        id: reports.id,
        title: reports.title,
        address: reports.address,
        status: reports.status,
        lat: reports.lat,
        lng: reports.lng,
        createdAt: reports.createdAt,
      })
      .from(reports)
      .where(and(...conditions))
      .orderBy(desc(reports.createdAt));
  }

  async findUrbanAgencies(): Promise<AgencyRow[]> {
    return this.databaseService.db
      .select()
      .from(agencies)
      .where(inArray(agencies.code, [...URBAN_AGENCY_CODES]))
      .orderBy(asc(agencies.id));
  }

  async findAllReportsForStats(): Promise<
    Array<{
      id: number;
      status: string;
      reportType: string;
      assignedAgencyId: number | null;
      dueDate: Date | null;
      resolvedAt: Date | null;
      lat: number;
      lng: number;
    }>
  > {
    return this.databaseService.db
      .select({
        id: reports.id,
        status: reports.status,
        reportType: reports.reportType,
        assignedAgencyId: reports.assignedAgencyId,
        dueDate: reports.dueDate,
        resolvedAt: reports.resolvedAt,
        lat: reports.lat,
        lng: reports.lng,
      })
      .from(reports);
  }

  async approveReport(
    id: number,
    data: ApproveReportUpdate,
  ): Promise<ReportRow | null> {
    return this.databaseService.db.transaction(async (tx) => {
      const [updated] = await tx
        .update(reports)
        .set({
          status: 'IN_PROGRESS',
          dispatcherId: data.dispatcherId,
          assignedAgencyId: data.assignedAgencyId,
          priority: data.priority,
          dueDate: data.dueDate,
          rejectCode: null,
          rejectReason: null,
        })
        .where(eq(reports.id, id))
        .returning();

      if (!updated) {
        return null;
      }

      await tx.insert(reportLogs).values({
        reportId: id,
        updatedByUserId: data.dispatcherId,
        status: 'IN_PROGRESS',
        progressPercent: updated.progressPercent,
        note:
          data.note?.trim() ||
          `Điều phối viên đã duyệt và phân công xử lý (ưu tiên: ${data.priority}).`,
      });

      return updated;
    });
  }

  async rejectReport(
    id: number,
    data: RejectReportUpdate,
  ): Promise<ReportRow | null> {
    return this.databaseService.db.transaction(async (tx) => {
      const [updated] = await tx
        .update(reports)
        .set({
          status: 'REJECTED',
          dispatcherId: data.dispatcherId,
          rejectCode: data.rejectCode,
          rejectReason: data.rejectReason?.trim() || null,
        })
        .where(eq(reports.id, id))
        .returning();

      if (!updated) {
        return null;
      }

      await tx.insert(reportLogs).values({
        reportId: id,
        updatedByUserId: data.dispatcherId,
        status: 'REJECTED',
        progressPercent: updated.progressPercent,
        note: data.rejectReason?.trim()
          ? `Từ chối (${data.rejectCode}): ${data.rejectReason.trim()}`
          : `Từ chối phản ánh (${data.rejectCode}).`,
      });

      return updated;
    });
  }

  async verifyReport(
    id: number,
    data: VerifyReportUpdate,
  ): Promise<ReportRow | null> {
    const now = new Date();
    const nextStatus: ReportStatusValue = data.approved
      ? 'RESOLVED'
      : 'IN_PROGRESS';

    return this.databaseService.db.transaction(async (tx) => {
      const [updated] = await tx
        .update(reports)
        .set(
          data.approved
            ? {
                status: nextStatus,
                dispatcherId: data.dispatcherId,
                verifiedAt: now,
                resolvedAt: now,
                progressPercent: 100,
              }
            : {
                status: nextStatus,
                dispatcherId: data.dispatcherId,
                progressPercent: 50,
              },
        )
        .where(eq(reports.id, id))
        .returning();

      if (!updated) {
        return null;
      }

      await tx.insert(reportLogs).values({
        reportId: id,
        updatedByUserId: data.dispatcherId,
        status: nextStatus,
        progressPercent: data.approved ? 100 : 50,
        note: data.approved
          ? data.note?.trim() || 'Điều phối viên nghiệm thu đạt yêu cầu.'
          : `Yêu cầu làm lại: ${data.note?.trim() || ''}`,
      });

      return updated;
    });
  }

  async createReport(data: CreateReportData): Promise<ReportRow> {
    return this.databaseService.db.transaction(async (tx) => {
      const [created] = await tx
        .insert(reports)
        .values({
          title: data.title,
          description: data.description,
          lat: data.lat,
          lng: data.lng,
          address: data.address,
          wardName: data.wardName,
          categoryId: data.categoryId,
          beforeImages: data.beforeImages,
          thumbnailUrl: data.thumbnailUrl,
          isAnonymous: data.isAnonymous,
          citizenId: data.citizenId,
          status: 'PENDING',
          priority: 'MEDIUM',
          progressPercent: 0,
          upvoteCount: 0,
          reportType: 'NORMAL',
          urgentStatus: null,
        })
        .returning();

      await tx.insert(reportLogs).values({
        reportId: created.id,
        updatedByUserId: data.citizenId,
        status: 'PENDING',
        progressPercent: 0,
        note: 'Người dân gửi phản ánh mới.',
        imageUrl: data.beforeImages[0] ?? null,
      });

      return created;
    });
  }

  async updateReport(
    id: number,
    data: UpdateReportData,
  ): Promise<ReportRow | null> {
    return this.databaseService.db.transaction(async (tx) => {
      const [updated] = await tx
        .update(reports)
        .set(data.patch)
        .where(eq(reports.id, id))
        .returning();

      if (!updated) {
        return null;
      }

      await tx.insert(reportLogs).values({
        reportId: id,
        updatedByUserId: data.userId,
        status: updated.status,
        progressPercent: updated.progressPercent,
        note: 'Người dân cập nhật nội dung phản ánh.',
      });

      return updated;
    });
  }

  async cancelReport(
    id: number,
    data: CancelReportData,
  ): Promise<ReportRow | null> {
    return this.databaseService.db.transaction(async (tx) => {
      const [updated] = await tx
        .update(reports)
        .set({ status: 'CANCELLED' })
        .where(eq(reports.id, id))
        .returning();

      if (!updated) {
        return null;
      }

      await tx.insert(reportLogs).values({
        reportId: id,
        updatedByUserId: data.userId,
        status: 'CANCELLED',
        progressPercent: updated.progressPercent,
        note: data.note?.trim() || 'Người dân đã hủy phản ánh.',
      });

      return updated;
    });
  }

  async addUpvote(reportId: number, userId: number): Promise<UpvoteResponse> {
    return this.databaseService.db.transaction(async (tx) => {
      const inserted = await tx
        .insert(reportUpvotes)
        .values({ reportId, userId })
        .onConflictDoNothing()
        .returning();

      if (inserted.length > 0) {
        const [updated] = await tx
          .update(reports)
          .set({ upvoteCount: sql`${reports.upvoteCount} + 1` })
          .where(eq(reports.id, reportId))
          .returning({ upvoteCount: reports.upvoteCount });

        return {
          reportId,
          upvoteCount: updated?.upvoteCount ?? 0,
          hasUpvoted: true,
        };
      }

      const [current] = await tx
        .select({ upvoteCount: reports.upvoteCount })
        .from(reports)
        .where(eq(reports.id, reportId))
        .limit(1);

      return {
        reportId,
        upvoteCount: current?.upvoteCount ?? 0,
        hasUpvoted: true,
      };
    });
  }

  async removeUpvote(
    reportId: number,
    userId: number,
  ): Promise<UpvoteResponse> {
    return this.databaseService.db.transaction(async (tx) => {
      const deleted = await tx
        .delete(reportUpvotes)
        .where(
          and(
            eq(reportUpvotes.reportId, reportId),
            eq(reportUpvotes.userId, userId),
          ),
        )
        .returning();

      if (deleted.length > 0) {
        const [updated] = await tx
          .update(reports)
          .set({ upvoteCount: sql`GREATEST(${reports.upvoteCount} - 1, 0)` })
          .where(eq(reports.id, reportId))
          .returning({ upvoteCount: reports.upvoteCount });

        return {
          reportId,
          upvoteCount: updated?.upvoteCount ?? 0,
          hasUpvoted: false,
        };
      }

      const [current] = await tx
        .select({ upvoteCount: reports.upvoteCount })
        .from(reports)
        .where(eq(reports.id, reportId))
        .limit(1);

      return {
        reportId,
        upvoteCount: current?.upvoteCount ?? 0,
        hasUpvoted: false,
      };
    });
  }

  async rateReport(
    id: number,
    data: RateReportData,
  ): Promise<ReportRow | null> {
    const isReopened = data.nextStatus === 'REOPENED';
    const reopenReason = isReopened
      ? data.feedbackNote ||
        `Người dân đánh giá không hài lòng (${data.rating}/5 sao).`
      : null;

    return this.databaseService.db.transaction(async (tx) => {
      const [updated] = await tx
        .update(reports)
        .set(
          isReopened
            ? {
                status: 'REOPENED',
                rating: data.rating,
                feedbackNote: data.feedbackNote,
                reopenReason,
                progressPercent: 50,
              }
            : {
                status: 'CLOSED',
                rating: data.rating,
                feedbackNote: data.feedbackNote,
              },
        )
        .where(eq(reports.id, id))
        .returning();

      if (!updated) {
        return null;
      }

      await tx.insert(reportLogs).values({
        reportId: id,
        updatedByUserId: data.userId,
        status: data.nextStatus,
        progressPercent: isReopened ? 50 : updated.progressPercent,
        note: isReopened
          ? `Người dân đánh giá ${data.rating}/5 sao và yêu cầu mở lại: ${reopenReason}`
          : data.feedbackNote
            ? `Người dân đánh giá ${data.rating}/5 sao: ${data.feedbackNote}`
            : `Người dân đánh giá ${data.rating}/5 sao và đóng phản ánh.`,
      });

      return updated;
    });
  }

  async reopenReport(
    id: number,
    data: ReopenReportData,
  ): Promise<ReportRow | null> {
    return this.databaseService.db.transaction(async (tx) => {
      const [updated] = await tx
        .update(reports)
        .set(
          data.reopenImages !== null
            ? {
                status: 'REOPENED',
                reopenReason: data.reopenReason,
                reopenImages: data.reopenImages,
                progressPercent: 50,
              }
            : {
                status: 'REOPENED',
                reopenReason: data.reopenReason,
                progressPercent: 50,
              },
        )
        .where(eq(reports.id, id))
        .returning();

      if (!updated) {
        return null;
      }

      await tx.insert(reportLogs).values({
        reportId: id,
        updatedByUserId: data.userId,
        status: 'REOPENED',
        progressPercent: 50,
        note: `Người dân mở lại phản ánh: ${data.reopenReason}`,
        imageUrl: data.reopenImages?.[0] ?? null,
      });

      return updated;
    });
  }
}
