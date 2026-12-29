import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import type { ReportStatusValue } from '../../database/schema/enums.js';
import { AgenciesRepository } from '../agencies/agencies.repository.js';
import type { ApproveReportDto } from './dto/approve-report.dto.js';
import type { ListReportsQueryDto } from './dto/list-reports-query.dto.js';
import type { RejectReportDto } from './dto/reject-report.dto.js';
import type { VerifyReportDto } from './dto/verify-report.dto.js';
import {
  DUPLICATE_RADIUS_METERS,
  type AgencyPerformanceStat,
  type DispatcherDashboardResponse,
  type DispatcherReportDetail,
  type DispatcherReportItem,
  type NearbyDuplicateReport,
  type PaginatedReportsResponse,
} from './entities/report.entity.js';
import { ReportStatusPolicy } from './report-status.policy.js';
import {
  ReportsRepository,
  type GeoCandidateRow,
  type JoinedReportRow,
} from './reports.repository.js';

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

  async findById(id: number): Promise<DispatcherReportDetail> {
    const [row, logs, geoCandidates] = await Promise.all([
      this.reportsRepository.findByIdWithRelations(id),
      this.reportsRepository.findLogsByReportId(id),
      this.reportsRepository.findActiveGeoCandidates(),
    ]);

    if (!row) {
      throw new NotFoundException(`Không tìm thấy phản ánh #${id}`);
    }

    return {
      ...this.mapJoinedReport(row, geoCandidates),
      logs,
    };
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
