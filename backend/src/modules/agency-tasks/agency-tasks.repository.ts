import { Injectable } from '@nestjs/common';
import {
  and,
  desc,
  eq,
  ilike,
  inArray,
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
  reports,
  users,
  type ReportPriority,
  type ReportRow,
  type ReportStatusValue,
} from '../../database/schema/index.js';

export const DEFAULT_AGENCY_TASK_STATUSES: readonly ReportStatusValue[] = [
  'IN_PROGRESS',
  'PENDING_VERIFICATION',
  'REOPENED',
  'RESOLVED',
];

const handlerUsers = alias(users, 'handler_users');

export interface JoinedAgencyTaskRow {
  report: ReportRow;
  categoryName: string | null;
  citizenName: string | null;
  citizenPhone: string | null;
  assignedAgencyCode: string | null;
  assignedAgencyName: string | null;
  handledByName: string | null;
}

export interface AgencyTasksSummary {
  total: number;
  unacknowledged: number;
  inProgress: number;
  pendingVerification: number;
  overdue: number;
}

export interface FindAgencyTasksFilter {
  agencyId: number;
  status?: ReportStatusValue;
  priority?: ReportPriority;
  search?: string;
  page: number;
  limit: number;
}

export interface AcknowledgeTaskUpdate {
  officerId: number;
  startedAt: Date;
}

export interface UpdateTaskProgressUpdate {
  officerId: number;
  progressPercent: number;
  handledByUserId: number;
  startedAt: Date;
  note?: string;
}

export interface SubmitResolutionUpdate {
  officerId: number;
  afterImages: string[];
  handledByUserId: number;
  startedAt: Date;
  note?: string;
}

export interface ReturnTaskUpdate {
  officerId: number;
  reason: string;
}

const prioritySortOrder = sql`CASE ${reports.priority} WHEN 'HIGH' THEN 0 WHEN 'MEDIUM' THEN 1 WHEN 'LOW' THEN 2 ELSE 3 END`;
const dueDateAscNullsLast = sql`${reports.dueDate} ASC NULLS LAST`;

@Injectable()
export class AgencyTasksRepository {
  constructor(private readonly databaseService: DatabaseService) {}

  async findTasksPaginated(
    filter: FindAgencyTasksFilter,
  ): Promise<{ items: JoinedAgencyTaskRow[]; total: number }> {
    const conditions: SQL[] = [eq(reports.assignedAgencyId, filter.agencyId)];

    if (filter.status) {
      conditions.push(eq(reports.status, filter.status));
    } else {
      conditions.push(
        inArray(reports.status, [...DEFAULT_AGENCY_TASK_STATUSES]),
      );
    }

    if (filter.priority) {
      conditions.push(eq(reports.priority, filter.priority));
    }

    if (filter.search) {
      const escaped = filter.search.replace(/[\\%_]/g, (c) => `\\${c}`);
      const pattern = `%${escaped}%`;
      const searchCond = or(
        ilike(reports.title, pattern),
        ilike(reports.description, pattern),
        ilike(reports.address, pattern),
        ilike(reports.wardName, pattern),
      );
      if (searchCond) {
        conditions.push(searchCond);
      }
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
        citizenName: users.fullName,
        citizenPhone: users.phone,
        assignedAgencyCode: agencies.code,
        assignedAgencyName: agencies.name,
        handledByName: handlerUsers.fullName,
      })
      .from(reports)
      .leftJoin(categories, eq(reports.categoryId, categories.id))
      .leftJoin(users, eq(reports.citizenId, users.id))
      .leftJoin(agencies, eq(reports.assignedAgencyId, agencies.id))
      .leftJoin(handlerUsers, eq(reports.handledByUserId, handlerUsers.id))
      .where(whereClause)
      .orderBy(
        prioritySortOrder,
        dueDateAscNullsLast,
        desc(reports.createdAt),
        desc(reports.id),
      )
      .limit(filter.limit)
      .offset(offset);

    return {
      items: rows,
      total: countResult?.total ?? 0,
    };
  }

  async getAgencyTaskSummary(agencyId: number): Promise<AgencyTasksSummary> {
    const [row] = await this.databaseService.db
      .select({
        total: sql<number>`count(*)::int`,
        unacknowledged: sql<number>`count(*) filter (where ${reports.status} = 'IN_PROGRESS' and ${reports.handledByUserId} is null)::int`,
        inProgress: sql<number>`count(*) filter (where ${reports.status} = 'IN_PROGRESS')::int`,
        pendingVerification: sql<number>`count(*) filter (where ${reports.status} = 'PENDING_VERIFICATION')::int`,
        overdue: sql<number>`count(*) filter (where ${reports.status} in ('IN_PROGRESS', 'PENDING_VERIFICATION', 'REOPENED') and ${reports.dueDate} is not null and ${reports.dueDate} < now())::int`,
      })
      .from(reports)
      .where(
        and(
          eq(reports.assignedAgencyId, agencyId),
          inArray(reports.status, [...DEFAULT_AGENCY_TASK_STATUSES]),
        ),
      );

    return {
      total: row?.total ?? 0,
      unacknowledged: row?.unacknowledged ?? 0,
      inProgress: row?.inProgress ?? 0,
      pendingVerification: row?.pendingVerification ?? 0,
      overdue: row?.overdue ?? 0,
    };
  }

  async findByIdWithRelations(id: number): Promise<JoinedAgencyTaskRow | null> {
    const [row] = await this.databaseService.db
      .select({
        report: reports,
        categoryName: categories.name,
        citizenName: users.fullName,
        citizenPhone: users.phone,
        assignedAgencyCode: agencies.code,
        assignedAgencyName: agencies.name,
        handledByName: handlerUsers.fullName,
      })
      .from(reports)
      .leftJoin(categories, eq(reports.categoryId, categories.id))
      .leftJoin(users, eq(reports.citizenId, users.id))
      .leftJoin(agencies, eq(reports.assignedAgencyId, agencies.id))
      .leftJoin(handlerUsers, eq(reports.handledByUserId, handlerUsers.id))
      .where(eq(reports.id, id))
      .limit(1);

    return row ?? null;
  }

  async acknowledgeTask(
    id: number,
    data: AcknowledgeTaskUpdate,
  ): Promise<ReportRow | null> {
    return this.databaseService.db.transaction(async (tx) => {
      const [updated] = await tx
        .update(reports)
        .set({
          handledByUserId: data.officerId,
          startedAt: data.startedAt,
        })
        .where(eq(reports.id, id))
        .returning();

      if (!updated) {
        return null;
      }

      await tx.insert(reportLogs).values({
        reportId: id,
        updatedByUserId: data.officerId,
        status: 'IN_PROGRESS',
        progressPercent: updated.progressPercent,
        note: 'Cán bộ hiện trường đã tiếp nhận nhiệm vụ.',
      });

      return updated;
    });
  }

  async updateTaskProgress(
    id: number,
    data: UpdateTaskProgressUpdate,
  ): Promise<ReportRow | null> {
    return this.databaseService.db.transaction(async (tx) => {
      const [updated] = await tx
        .update(reports)
        .set({
          progressPercent: data.progressPercent,
          handledByUserId: data.handledByUserId,
          startedAt: data.startedAt,
        })
        .where(eq(reports.id, id))
        .returning();

      if (!updated) {
        return null;
      }

      await tx.insert(reportLogs).values({
        reportId: id,
        updatedByUserId: data.officerId,
        status: 'IN_PROGRESS',
        progressPercent: data.progressPercent,
        note:
          data.note?.trim() ||
          `Cập nhật tiến độ xử lý: ${data.progressPercent}%.`,
      });

      return updated;
    });
  }

  async submitResolution(
    id: number,
    data: SubmitResolutionUpdate,
  ): Promise<ReportRow | null> {
    return this.databaseService.db.transaction(async (tx) => {
      const [updated] = await tx
        .update(reports)
        .set({
          status: 'PENDING_VERIFICATION',
          afterImages: data.afterImages,
          progressPercent: 100,
          handledByUserId: data.handledByUserId,
          startedAt: data.startedAt,
        })
        .where(eq(reports.id, id))
        .returning();

      if (!updated) {
        return null;
      }

      await tx.insert(reportLogs).values({
        reportId: id,
        updatedByUserId: data.officerId,
        status: 'PENDING_VERIFICATION',
        progressPercent: 100,
        imageUrl: data.afterImages[0],
        note:
          data.note?.trim() ||
          'Đã hoàn thành xử lý hiện trường và nộp ảnh chờ nghiệm thu.',
      });

      return updated;
    });
  }

  async returnTask(
    id: number,
    data: ReturnTaskUpdate,
  ): Promise<ReportRow | null> {
    return this.databaseService.db.transaction(async (tx) => {
      const [updated] = await tx
        .update(reports)
        .set({
          status: 'PENDING',
          assignedAgencyId: null,
          handledByUserId: null,
          startedAt: null,
          progressPercent: 0,
        })
        .where(eq(reports.id, id))
        .returning();

      if (!updated) {
        return null;
      }

      await tx.insert(reportLogs).values({
        reportId: id,
        updatedByUserId: data.officerId,
        status: 'PENDING',
        progressPercent: 0,
        note: `Đơn vị trả nhiệm vụ: ${data.reason}`,
      });

      return updated;
    });
  }
}
