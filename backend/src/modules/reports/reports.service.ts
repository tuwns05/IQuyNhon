import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import type { AuthUser } from '../../common/types/auth-user.interface.js';
import type {
  ReportStatusValue,
} from '../../database/schema/enums.js';
import { AgenciesRepository } from '../agencies/agencies.repository.js';
import { CategoriesRepository } from '../categories/categories.repository.js';
import { GeoService } from '../geo/geo.service.js';
import type { ApproveReportDto } from './dto/approve-report.dto.js';
import type { CancelReportDto } from './dto/cancel-report.dto.js';
import type { CreateReportDto } from './dto/create-report.dto.js';
import type { ListReportsQueryDto } from './dto/list-reports-query.dto.js';
import type { MyReportsQueryDto } from './dto/my-reports-query.dto.js';
import type { RateReportDto } from './dto/rate-report.dto.js';
import type { RejectReportDto } from './dto/reject-report.dto.js';
import type { ReopenReportDto } from './dto/reopen-report.dto.js';
import type { UpdateReportDto } from './dto/update-report.dto.js';
import type { VerifyReportDto } from './dto/verify-report.dto.js';
import {
  DUPLICATE_RADIUS_METERS,
  type AgencyPerformanceStat,
  type DispatcherDashboardResponse,
  type DispatcherReportDetail,
  type DispatcherReportItem,
  type MyReportItem,
  type NearbyDuplicateReport,
  type PaginatedMyReportsResponse,
  type PaginatedReportsResponse,
  type UpvoteResponse,
} from './entities/report.entity.js';
import { ReportStatusPolicy } from './report-status.policy.js';
import {
  ReportsRepository,
  type GeoCandidateRow,
  type JoinedReportRow,
  type UpdateReportPatch,
} from './reports.repository.js';

const PUBLIC_REPORT_STATUSES: readonly ReportStatusValue[] = [
  'IN_PROGRESS',
  'PENDING_VERIFICATION',
  'RESOLVED',
  'CLOSED',
  'REOPENED',
];

const NON_UPVOTEABLE_STATUSES: readonly ReportStatusValue[] = [
  'PENDING',
  'REJECTED',
  'CANCELLED',
];

export function haversineDistanceMeters(
  lat1: number,
  lng1: number,
  lat2: number,
  lng2: number,
): number {
  const earthRadiusMeters = 6371000;
  const toRad = (deg: number) => (deg * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLng = toRad(lng2 - lng1);
  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(toRad(lat1)) *
      Math.cos(toRad(lat2)) *
      Math.sin(dLng / 2) *
      Math.sin(dLng / 2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  return Math.round(earthRadiusMeters * c);
}

@Injectable()
export class ReportsService {
  constructor(
    private readonly reportsRepository: ReportsRepository,
    private readonly reportStatusPolicy: ReportStatusPolicy,
    private readonly agenciesRepository: AgenciesRepository,
    private readonly geoService: GeoService,
    private readonly categoriesRepository: CategoriesRepository,
  ) {}

  async getDashboard(): Promise<DispatcherDashboardResponse> {
    const [urbanAgencies, allReports] = await Promise.all([
      this.reportsRepository.findUrbanAgencies(),
      this.reportsRepository.findAllReportsForStats(),
    ]);

    const now = new Date();
    const summary = {
      total: allReports.length,
      pending: 0,
      inProgress: 0,
      pendingVerification: 0,
      resolved: 0,
      closed: 0,
      reopened: 0,
      rejected: 0,
      cancelled: 0,
      overdue: 0,
      urgentPending: 0,
      duplicateFlagged: 0,
    };

    const agencyMap = new Map<number, AgencyPerformanceStat>();
    for (const agency of urbanAgencies) {
      agencyMap.set(agency.id, {
        agencyId: agency.id,
        code: agency.code,
        name: agency.name,
        hotline: agency.hotline,
        isActive: agency.isActive,
        totalAssigned: 0,
        inProgress: 0,
        pendingVerification: 0,
        resolved: 0,
        closed: 0,
        reopened: 0,
        overdue: 0,
        onTimeCompleted: 0,
        onTimeRate: 0,
      });
    }

    const activePendingCandidates = allReports.filter(
      (r) => r.status !== 'CANCELLED' && r.status !== 'REJECTED',
    );

    for (const report of allReports) {
      switch (report.status) {
        case 'PENDING':
          summary.pending += 1;
          if (report.reportType === 'URGENT') {
            summary.urgentPending += 1;
          }
          if (
            activePendingCandidates.some(
              (other) =>
                other.id !== report.id &&
                haversineDistanceMeters(
                  report.lat,
                  report.lng,
                  other.lat,
                  other.lng,
                ) <= DUPLICATE_RADIUS_METERS,
            )
          ) {
            summary.duplicateFlagged += 1;
          }
          break;
        case 'IN_PROGRESS':
          summary.inProgress += 1;
          break;
        case 'PENDING_VERIFICATION':
          summary.pendingVerification += 1;
          break;
        case 'RESOLVED':
          summary.resolved += 1;
          break;
        case 'CLOSED':
          summary.closed += 1;
          break;
        case 'REOPENED':
          summary.reopened += 1;
          break;
        case 'REJECTED':
          summary.rejected += 1;
          break;
        case 'CANCELLED':
          summary.cancelled += 1;
          break;
      }

      const isActiveOverdue =
        (report.status === 'IN_PROGRESS' ||
          report.status === 'PENDING_VERIFICATION' ||
          report.status === 'REOPENED') &&
        report.dueDate !== null &&
        report.dueDate.getTime() < now.getTime();

      if (isActiveOverdue) {
        summary.overdue += 1;
      }

      if (report.assignedAgencyId !== null) {
        const stat = agencyMap.get(report.assignedAgencyId);
        if (stat) {
          stat.totalAssigned += 1;
          if (report.status === 'IN_PROGRESS') stat.inProgress += 1;
          if (report.status === 'PENDING_VERIFICATION') {
            stat.pendingVerification += 1;
          }
          if (report.status === 'RESOLVED') stat.resolved += 1;
          if (report.status === 'CLOSED') stat.closed += 1;
          if (report.status === 'REOPENED') stat.reopened += 1;
          if (isActiveOverdue) stat.overdue += 1;

          if (report.status === 'RESOLVED' || report.status === 'CLOSED') {
            const completedOnTime =
              report.dueDate === null ||
              report.resolvedAt === null ||
              report.resolvedAt.getTime() <= report.dueDate.getTime();
            if (completedOnTime) {
              stat.onTimeCompleted += 1;
            }
          }
        }
      }
    }

    const agenciesStats = Array.from(agencyMap.values()).map((stat) => {
      const completed = stat.resolved + stat.closed;
      return {
        ...stat,
        onTimeRate:
          completed > 0
            ? Math.round((stat.onTimeCompleted / completed) * 100)
            : 0,
      };
    });

    return {
      summary,
      agencies: agenciesStats,
    };
  }

  async list(query: ListReportsQueryDto): Promise<PaginatedReportsResponse> {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;

    const [{ items, total }, geoCandidates] = await Promise.all([
      this.reportsRepository.findManyPaginated({
        status: query.status,
        priority: query.priority,
        reportType: query.reportType,
        categoryId: query.categoryId,
        agencyId: query.agencyId,
        wardName: query.wardName?.trim() || undefined,
        search: query.search?.trim() || undefined,
        page,
        limit,
      }),
      this.reportsRepository.findActiveGeoCandidates(),
    ]);

    return {
      items: items.map((row) => this.mapJoinedReport(row, geoCandidates)),
      meta: {
        page,
        limit,
        total,
        totalPages: Math.max(1, Math.ceil(total / limit)),
      },
    };
  }

  async listMyReports(
    query: MyReportsQueryDto,
    user: AuthUser,
  ): Promise<PaginatedMyReportsResponse> {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;

    const [{ items, total }, geoCandidates] = await Promise.all([
      this.reportsRepository.findMyReportsPaginated({
        citizenId: user.id,
        status: query.status,
        page,
        limit,
      }),
      this.reportsRepository.findActiveGeoCandidates(),
    ]);

    return {
      items: items.map((row): MyReportItem => ({
        ...this.mapJoinedReport(row, geoCandidates),
        rating: row.report.rating,
        feedbackNote: row.report.feedbackNote,
        reopenReason: row.report.reopenReason,
        reopenImages: row.report.reopenImages ?? null,
        hasUpvoted: row.hasUpvoted,
        handledByName: row.handledByName,
      })),
      meta: {
        page,
        limit,
        total,
        totalPages: Math.max(1, Math.ceil(total / limit)),
      },
    };
  }

  async create(
    dto: CreateReportDto,
    user: AuthUser,
  ): Promise<DispatcherReportDetail> {
    const [geo, category] = await Promise.all([
      this.geoService.reverseGeocode({
        lat: dto.lat,
        lng: dto.lng,
        checkDuplicate: false,
      }),
      this.categoriesRepository.findByIdWithAgency(dto.categoryId),
    ]);

    if (!category) {
      throw new BadRequestException(
        `Không tìm thấy danh mục #${dto.categoryId}`,
      );
    }

    const beforeImages = dto.beforeImages ?? [];
    const created = await this.reportsRepository.createReport({
      citizenId: user.id,
      title: dto.title.trim(),
      description: dto.description.trim(),
      lat: dto.lat,
      lng: dto.lng,
      address: dto.address.trim(),
      wardName: geo.wardName,
      categoryId: dto.categoryId,
      beforeImages,
      thumbnailUrl: dto.thumbnailUrl ?? beforeImages[0] ?? null,
      isAnonymous: dto.isAnonymous ?? false,
    });

    return this.findById(created.id, user);
  }

  async findById(
    id: number,
    user?: AuthUser,
  ): Promise<DispatcherReportDetail> {
    const [row, logs, geoCandidates, hasUpvoted] = await Promise.all([
      this.reportsRepository.findByIdWithRelations(id),
      this.reportsRepository.findLogsByReportId(id),
      this.reportsRepository.findActiveGeoCandidates(),
      user
        ? this.reportsRepository.hasUserUpvoted(id, user.id)
        : Promise.resolve(false),
    ]);

    if (!row) {
      throw new NotFoundException(`Không tìm thấy phản ánh #${id}`);
    }

    if (user) {
      this.assertCanViewReport(row, user);
    }

    return {
      ...this.mapJoinedReport(row, geoCandidates),
      logs,
      rating: row.report.rating,
      feedbackNote: row.report.feedbackNote,
      reopenReason: row.report.reopenReason,
      reopenImages: row.report.reopenImages ?? null,
      hasUpvoted,
      handledByName: row.handledByName,
    };
  }

  async update(
    id: number,
    dto: UpdateReportDto,
    user: AuthUser,
  ): Promise<DispatcherReportDetail> {
    const existing = await this.reportsRepository.findByIdWithRelations(id);
    if (!existing) {
      throw new NotFoundException(`Không tìm thấy phản ánh #${id}`);
    }

    this.assertOwner(existing, user.id);

    if (existing.report.status !== 'PENDING') {
      throw new BadRequestException(
        'Chỉ có thể chỉnh sửa phản ánh khi đang ở trạng thái chờ duyệt (PENDING)',
      );
    }

    const patch: UpdateReportPatch = {};

    if (dto.title !== undefined) {
      patch.title = dto.title.trim();
    }
    if (dto.description !== undefined) {
      patch.description = dto.description.trim();
    }
    if (dto.address !== undefined) {
      patch.address = dto.address.trim();
    }
    if (dto.beforeImages !== undefined) {
      patch.beforeImages = dto.beforeImages;
    }
    if (dto.thumbnailUrl !== undefined) {
      patch.thumbnailUrl = dto.thumbnailUrl;
    }
    if (dto.isAnonymous !== undefined) {
      patch.isAnonymous = dto.isAnonymous;
    }

    if (dto.lat !== undefined || dto.lng !== undefined) {
      const nextLat = dto.lat ?? existing.report.lat;
      const nextLng = dto.lng ?? existing.report.lng;
      const geo = await this.geoService.reverseGeocode({
        lat: nextLat,
        lng: nextLng,
        checkDuplicate: false,
      });
      patch.lat = nextLat;
      patch.lng = nextLng;
      patch.wardName = geo.wardName;
    }

    if (dto.categoryId !== undefined) {
      const category = await this.categoriesRepository.findByIdWithAgency(
        dto.categoryId,
      );
      if (!category) {
        throw new BadRequestException(
          `Không tìm thấy danh mục #${dto.categoryId}`,
        );
      }
      patch.categoryId = dto.categoryId;
    }

    await this.reportsRepository.updateReport(id, {
      userId: user.id,
      patch,
    });

    return this.findById(id, user);
  }

  async cancel(
    id: number,
    dto: CancelReportDto,
    user: AuthUser,
  ): Promise<DispatcherReportDetail> {
    const existing = await this.reportsRepository.findByIdWithRelations(id);
    if (!existing) {
      throw new NotFoundException(`Không tìm thấy phản ánh #${id}`);
    }

    this.assertOwner(existing, user.id);

    const { status, reportType, handledByUserId } = existing.report;
    const isAllowed =
      status === 'PENDING' ||
      (status === 'IN_PROGRESS' &&
        reportType === 'URGENT' &&
        handledByUserId === null);

    if (!isAllowed) {
      throw new BadRequestException(
        'Chỉ có thể hủy phản ánh đang chờ duyệt hoặc phản ánh khẩn cấp chưa có cán bộ tiếp nhận',
      );
    }

    this.reportStatusPolicy.assertTransition(status, 'CANCELLED');

    await this.reportsRepository.cancelReport(id, {
      userId: user.id,
      note: dto.note,
    });

    return this.findById(id, user);
  }

  async upvote(id: number, user: AuthUser): Promise<UpvoteResponse> {
    const existing = await this.reportsRepository.findByIdWithRelations(id);
    if (!existing) {
      throw new NotFoundException(`Không tìm thấy phản ánh #${id}`);
    }

    this.assertUpvoteable(existing);
    return this.reportsRepository.addUpvote(id, user.id);
  }

  async removeUpvote(id: number, user: AuthUser): Promise<UpvoteResponse> {
    const existing = await this.reportsRepository.findByIdWithRelations(id);
    if (!existing) {
      throw new NotFoundException(`Không tìm thấy phản ánh #${id}`);
    }

    this.assertUpvoteable(existing);
    return this.reportsRepository.removeUpvote(id, user.id);
  }

  async rate(
    id: number,
    dto: RateReportDto,
    user: AuthUser,
  ): Promise<DispatcherReportDetail> {
    const existing = await this.reportsRepository.findByIdWithRelations(id);
    if (!existing) {
      throw new NotFoundException(`Không tìm thấy phản ánh #${id}`);
    }

    this.assertOwner(existing, user.id);

    if (existing.report.status !== 'RESOLVED') {
      throw new BadRequestException(
        'Chỉ có thể đánh giá phản ánh đã ở trạng thái đã xử lý (RESOLVED)',
      );
    }

    const nextStatus = dto.rating >= 3 ? 'CLOSED' : 'REOPENED';
    this.reportStatusPolicy.assertTransition(
      existing.report.status,
      nextStatus,
    );

    await this.reportsRepository.rateReport(id, {
      userId: user.id,
      rating: dto.rating,
      feedbackNote: dto.feedbackNote?.trim() || null,
      nextStatus,
    });

    return this.findById(id, user);
  }

  async reopen(
    id: number,
    dto: ReopenReportDto,
    user: AuthUser,
  ): Promise<DispatcherReportDetail> {
    const existing = await this.reportsRepository.findByIdWithRelations(id);
    if (!existing) {
      throw new NotFoundException(`Không tìm thấy phản ánh #${id}`);
    }

    this.assertOwner(existing, user.id);

    if (existing.report.status !== 'RESOLVED') {
      throw new BadRequestException(
        'Chỉ có thể mở lại phản ánh đã ở trạng thái đã xử lý (RESOLVED)',
      );
    }

    this.reportStatusPolicy.assertTransition(
      existing.report.status,
      'REOPENED',
    );

    await this.reportsRepository.reopenReport(id, {
      userId: user.id,
      reopenReason: dto.reopenReason.trim(),
      reopenImages: dto.reopenImages ?? null,
    });

    return this.findById(id, user);
  }

  async approve(
    id: number,
    dto: ApproveReportDto,
    dispatcherId: number,
  ): Promise<DispatcherReportDetail> {
    const existing = await this.reportsRepository.findByIdWithRelations(id);
    if (!existing) {
      throw new NotFoundException(`Không tìm thấy phản ánh #${id}`);
    }

    this.reportStatusPolicy.assertTransition(
      existing.report.status,
      'IN_PROGRESS',
    );

    const agency = await this.agenciesRepository.findById(dto.assignedAgencyId);
    if (!agency) {
      throw new BadRequestException(
        `Không tìm thấy đơn vị #${dto.assignedAgencyId}`,
      );
    }

    const dueDate = new Date(dto.dueDate);
    if (Number.isNaN(dueDate.getTime())) {
      throw new BadRequestException('Hạn chót xử lý không hợp lệ');
    }

    await this.reportsRepository.approveReport(id, {
      dispatcherId,
      assignedAgencyId: dto.assignedAgencyId,
      priority: dto.priority,
      dueDate,
      note: dto.note,
    });

    return this.findById(id);
  }

  async reject(
    id: number,
    dto: RejectReportDto,
    dispatcherId: number,
  ): Promise<DispatcherReportDetail> {
    const existing = await this.reportsRepository.findByIdWithRelations(id);
    if (!existing) {
      throw new NotFoundException(`Không tìm thấy phản ánh #${id}`);
    }

    this.reportStatusPolicy.assertTransition(
      existing.report.status,
      'REJECTED',
    );

    await this.reportsRepository.rejectReport(id, {
      dispatcherId,
      rejectCode: dto.rejectCode,
      rejectReason: dto.rejectReason ?? null,
    });

    return this.findById(id);
  }

  async verify(
    id: number,
    dto: VerifyReportDto,
    dispatcherId: number,
  ): Promise<DispatcherReportDetail> {
    const existing = await this.reportsRepository.findByIdWithRelations(id);
    if (!existing) {
      throw new NotFoundException(`Không tìm thấy phản ánh #${id}`);
    }

    const nextStatus: ReportStatusValue = dto.approved
      ? 'RESOLVED'
      : 'IN_PROGRESS';
    this.reportStatusPolicy.assertTransition(
      existing.report.status,
      nextStatus,
    );

    if (!dto.approved && (!dto.note || dto.note.trim().length === 0)) {
      throw new BadRequestException(
        'Vui lòng nhập lý do/yêu cầu làm lại khi chưa nghiệm thu đạt',
      );
    }

    await this.reportsRepository.verifyReport(id, {
      dispatcherId,
      approved: dto.approved,
      note: dto.note ?? null,
    });

    return this.findById(id);
  }

  canChangeStatus(from: ReportStatusValue, to: ReportStatusValue): boolean {
    return this.reportStatusPolicy.canTransition(from, to);
  }

  private isPublicReport(row: JoinedReportRow): boolean {
    const { status, reportType, urgentStatus } = row.report;
    if (!PUBLIC_REPORT_STATUSES.includes(status)) {
      return false;
    }
    return !(reportType === 'URGENT' && urgentStatus === 'UNVERIFIED');
  }

  private assertCanViewReport(row: JoinedReportRow, user: AuthUser): void {
    if (user.role === 'dispatcher') {
      return;
    }
    if (user.role === 'citizen') {
      if (row.report.citizenId === user.id || this.isPublicReport(row)) {
        return;
      }
      throw new ForbiddenException('Bạn không có quyền xem phản ánh này');
    }
    if (user.role === 'agency') {
      if (
        (user.agencyId !== null &&
          row.report.assignedAgencyId === user.agencyId) ||
        this.isPublicReport(row)
      ) {
        return;
      }
      throw new ForbiddenException('Bạn không có quyền xem phản ánh này');
    }
  }

  private assertOwner(row: JoinedReportRow, userId: number): void {
    if (row.report.citizenId !== userId) {
      throw new ForbiddenException(
        'Bạn không có quyền thao tác trên phản ánh của người khác',
      );
    }
  }

  private assertUpvoteable(row: JoinedReportRow): void {
    const { status, reportType, urgentStatus } = row.report;
    if (NON_UPVOTEABLE_STATUSES.includes(status)) {
      throw new BadRequestException(
        'Không thể đồng tình với phản ánh ở trạng thái hiện tại',
      );
    }
    if (reportType === 'URGENT' && urgentStatus === 'UNVERIFIED') {
      throw new BadRequestException(
        'Không thể đồng tình với phản ánh khẩn cấp chưa được xác minh',
      );
    }
  }

  private findNearbyDuplicates(
    reportId: number,
    lat: number,
    lng: number,
    candidates: GeoCandidateRow[],
  ): NearbyDuplicateReport[] {
    const duplicates: NearbyDuplicateReport[] = [];
    for (const candidate of candidates) {
      if (candidate.id === reportId) continue;
      const distanceMeters = haversineDistanceMeters(
        lat,
        lng,
        candidate.lat,
        candidate.lng,
      );
      if (distanceMeters <= DUPLICATE_RADIUS_METERS) {
        duplicates.push({
          id: candidate.id,
          title: candidate.title,
          address: candidate.address,
          status: candidate.status,
          distanceMeters,
          createdAt: candidate.createdAt,
        });
      }
    }
    return duplicates.sort((a, b) => a.distanceMeters - b.distanceMeters);
  }

  private mapJoinedReport(
    row: JoinedReportRow,
    geoCandidates: GeoCandidateRow[],
  ): DispatcherReportItem {
    const { report } = row;
    const duplicates = this.findNearbyDuplicates(
      report.id,
      report.lat,
      report.lng,
      geoCandidates,
    );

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
      rejectCode: report.rejectCode,
      rejectReason: report.rejectReason,
      reportType: report.reportType,
      urgentStatus: report.urgentStatus,
      categoryId: report.categoryId,
      categoryName: row.categoryName,
      defaultAgencyId: row.defaultAgencyId,
      citizenId: report.citizenId,
      citizenName: report.isAnonymous ? 'Ẩn danh' : row.citizenName,
      citizenPhone: report.isAnonymous ? null : row.citizenPhone,
      dispatcherId: report.dispatcherId,
      assignedAgencyId: report.assignedAgencyId,
      assignedAgencyCode: row.assignedAgencyCode,
      assignedAgencyName: row.assignedAgencyName,
      handledByUserId: report.handledByUserId,
      startedAt: report.startedAt,
      verifiedAt: report.verifiedAt,
      dueDate: report.dueDate,
      resolvedAt: report.resolvedAt,
      createdAt: report.createdAt,
      duplicateCount: duplicates.length,
      duplicateReports: duplicates,
    };
  }
}
