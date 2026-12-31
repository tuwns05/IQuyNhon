import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { assertAgencyScope } from '../../common/policies/agency-scope.policy.js';
import type { AuthUser } from '../../common/types/auth-user.interface.js';
import type {
  ReportPriority,
  ReportStatusValue,
  ReportType,
  UrgentStatus,
} from '../../database/schema/enums.js';
import { ReportStatusPolicy } from '../reports/report-status.policy.js';
import type { ListAgencyTasksQueryDto } from './dto/list-agency-tasks-query.dto.js';
import type { ReturnTaskDto } from './dto/return-task.dto.js';
import type { SubmitResolutionDto } from './dto/submit-resolution.dto.js';
import type { UpdateTaskProgressDto } from './dto/update-task-progress.dto.js';
import {
  AgencyTasksRepository,
  type AgencyTasksSummary,
  type JoinedAgencyTaskRow,
} from './agency-tasks.repository.js';

export interface AgencyTaskItem {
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
  status: ReportStatusValue;
  priority: ReportPriority;
  progressPercent: number;
  upvoteCount: number;
  reportType: ReportType;
  urgentStatus: UrgentStatus | null;
  categoryId: number;
  categoryName: string | null;
  citizenName: string | null;
  citizenPhone: string | null;
  assignedAgencyId: number | null;
  assignedAgencyCode: string | null;
  assignedAgencyName: string | null;
  handledByUserId: number | null;
  handledByName: string | null;
  startedAt: Date | null;
  dueDate: Date | null;
  resolvedAt: Date | null;
  createdAt: Date;
}

export interface PaginatedAgencyTasksResponse {
  items: AgencyTaskItem[];
  meta: {
    page: number;
    limit: number;
    total: number;
    totalPages: number;
  };
  summary: AgencyTasksSummary;
}

export interface ReturnTaskResponse {
  id: number;
  status: 'PENDING';
  returned: true;
}

@Injectable()
export class AgencyTasksService {
  constructor(
    private readonly agencyTasksRepository: AgencyTasksRepository,
    private readonly reportStatusPolicy: ReportStatusPolicy,
  ) {}

  async listTasks(
    user: AuthUser,
    query: ListAgencyTasksQueryDto,
  ): Promise<PaginatedAgencyTasksResponse> {
    if (user.agencyId === null) {
      throw new ForbiddenException(
        'Tài khoản cán bộ hiện trường chưa được gắn đơn vị xử lý',
      );
    }

    const page = query.page ?? 1;
    const limit = query.limit ?? 20;

    const [{ items, total }, summary] = await Promise.all([
      this.agencyTasksRepository.findTasksPaginated({
        agencyId: user.agencyId,
        status: query.status,
        priority: query.priority,
        search: query.search?.trim() || undefined,
        page,
        limit,
      }),
      this.agencyTasksRepository.getAgencyTaskSummary(user.agencyId),
    ]);

    return {
      items: items.map((row) => this.mapJoinedTask(row)),
      meta: {
        page,
        limit,
        total,
        totalPages: Math.max(1, Math.ceil(total / limit)),
      },
      summary,
    };
  }

  async acknowledge(id: number, user: AuthUser): Promise<AgencyTaskItem> {
    const existing = await this.getScopedTaskOrThrow(id, user);

    if (existing.report.status !== 'IN_PROGRESS') {
      throw new BadRequestException(
        'Chỉ có thể tiếp nhận nhiệm vụ đang ở trạng thái IN_PROGRESS',
      );
    }

    if (
      existing.report.handledByUserId !== null &&
      existing.report.handledByUserId !== user.id
    ) {
      throw new ConflictException(
        'Nhiệm vụ này đã được một cán bộ khác tiếp nhận',
      );
    }

    await this.agencyTasksRepository.acknowledgeTask(id, {
      officerId: user.id,
      startedAt: existing.report.startedAt ?? new Date(),
    });

    return this.getTaskItemOrThrow(id);
  }

  async updateProgress(
    id: number,
    dto: UpdateTaskProgressDto,
    user: AuthUser,
  ): Promise<AgencyTaskItem> {
    const existing = await this.getScopedTaskOrThrow(id, user);

    if (existing.report.status !== 'IN_PROGRESS') {
      throw new BadRequestException(
        'Chỉ có thể cập nhật tiến độ cho nhiệm vụ đang ở trạng thái IN_PROGRESS',
      );
    }

    await this.agencyTasksRepository.updateTaskProgress(id, {
      officerId: user.id,
      progressPercent: dto.progressPercent,
      handledByUserId: existing.report.handledByUserId ?? user.id,
      startedAt: existing.report.startedAt ?? new Date(),
      note: dto.note,
    });

    return this.getTaskItemOrThrow(id);
  }

  async submitResolution(
    id: number,
    dto: SubmitResolutionDto,
    user: AuthUser,
  ): Promise<AgencyTaskItem> {
    const existing = await this.getScopedTaskOrThrow(id, user);

    const afterImages = (dto.afterImages ?? [])
      .map((img) => img.trim())
      .filter((img) => img.length > 0);
    if (afterImages.length === 0) {
      throw new BadRequestException(
        'Cần cung cấp ít nhất 1 ảnh minh chứng sau xử lý',
      );
    }

    this.reportStatusPolicy.assertTransition(
      existing.report.status,
      'PENDING_VERIFICATION',
    );

    await this.agencyTasksRepository.submitResolution(id, {
      officerId: user.id,
      afterImages,
      handledByUserId: existing.report.handledByUserId ?? user.id,
      startedAt: existing.report.startedAt ?? new Date(),
      note: dto.note,
    });

    return this.getTaskItemOrThrow(id);
  }

  async returnTask(
    id: number,
    dto: ReturnTaskDto,
    user: AuthUser,
  ): Promise<ReturnTaskResponse> {
    const existing = await this.getScopedTaskOrThrow(id, user);

    const reason = dto.reason.trim();
    if (reason.length < 5) {
      throw new BadRequestException(
        'Lý do trả nhiệm vụ phải có ít nhất 5 ký tự',
      );
    }

    this.reportStatusPolicy.assertTransition(existing.report.status, 'PENDING');

    await this.agencyTasksRepository.returnTask(id, {
      officerId: user.id,
      reason,
    });

    return {
      id,
      status: 'PENDING',
      returned: true,
    };
  }

  private async getScopedTaskOrThrow(
    id: number,
    user: AuthUser,
  ): Promise<JoinedAgencyTaskRow> {
    const existing = await this.agencyTasksRepository.findByIdWithRelations(id);
    if (!existing) {
      throw new NotFoundException(`Không tìm thấy nhiệm vụ #${id}`);
    }

    if (existing.report.assignedAgencyId === null) {
      throw new ForbiddenException(
        'Nhiệm vụ này chưa được phân công cho đơn vị nào',
      );
    }

    assertAgencyScope(user, existing.report.assignedAgencyId);
    return existing;
  }

  private async getTaskItemOrThrow(id: number): Promise<AgencyTaskItem> {
    const updated = await this.agencyTasksRepository.findByIdWithRelations(id);
    if (!updated) {
      throw new NotFoundException(`Không tìm thấy nhiệm vụ #${id}`);
    }
    return this.mapJoinedTask(updated);
  }

  private mapJoinedTask(row: JoinedAgencyTaskRow): AgencyTaskItem {
    const { report } = row;
    return {
      id: report.id,
      title: report.title,
      description: report.description,
      lat: report.lat,
      lng: report.lng,
      address: report.address,
      wardName: report.wardName,
      beforeImages: report.beforeImages ?? [],
      afterImages: report.afterImages ?? [],
      thumbnailUrl: report.thumbnailUrl,
      isAnonymous: report.isAnonymous,
      status: report.status,
      priority: report.priority,
      progressPercent: report.progressPercent,
      upvoteCount: report.upvoteCount,
      reportType: report.reportType,
      urgentStatus: report.urgentStatus,
      categoryId: report.categoryId,
      categoryName: row.categoryName,
      citizenName: report.isAnonymous ? 'Ẩn danh' : row.citizenName,
      citizenPhone: report.isAnonymous ? null : row.citizenPhone,
      assignedAgencyId: report.assignedAgencyId,
      assignedAgencyCode: row.assignedAgencyCode,
      assignedAgencyName: row.assignedAgencyName,
      handledByUserId: report.handledByUserId,
      handledByName: row.handledByName,
      startedAt: report.startedAt,
      dueDate: report.dueDate,
      resolvedAt: report.resolvedAt,
      createdAt: report.createdAt,
    };
  }
}
