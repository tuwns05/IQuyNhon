import {
  BadRequestException,
  ForbiddenException,
  NotFoundException,
} from '@nestjs/common';
import type { AuthUser } from '../../common/types/auth-user.interface.js';
import type { DatabaseService } from '../../database/database.service.js';
import type { AgenciesRepository } from '../agencies/agencies.repository.js';
import type { CategoriesRepository } from '../categories/categories.repository.js';
import type { GeoService } from '../geo/geo.service.js';
import { ReportStatusPolicy } from './report-status.policy.js';
import {
  ReportsRepository,
  type JoinedReportRow,
} from './reports.repository.js';
import {
  ReportsService,
  haversineDistanceMeters,
} from './reports.service.js';

function createJoinedReport(
  overrides: Partial<JoinedReportRow['report']> = {},
): JoinedReportRow {
  return {
    report: {
      id: 1,
      title: 'Rác thải tồn đọng',
      description: 'Bãi rác trước số 10 Nguyễn Huệ',
      lat: 13.7765,
      lng: 109.2233,
      address: '10 Nguyễn Huệ, Quy Nhơn',
      wardName: 'Quy Nhơn',
      beforeImages: ['https://example.com/before.jpg'],
      afterImages: null,
      thumbnailUrl: null,
      isAnonymous: false,
      status: 'PENDING',
      priority: 'MEDIUM',
      progressPercent: 0,
      upvoteCount: 3,
      rejectCode: null,
      rejectReason: null,
      rating: null,
      feedbackNote: null,
      reopenReason: null,
      reopenImages: null,
      reportType: 'NORMAL',
      urgentStatus: null,
      categoryId: 1,
      emergencyTypeId: null,
      emergencyEventId: null,
      citizenId: 10,
      dispatcherId: null,
      assignedAgencyId: null,
      handledByUserId: null,
      startedAt: null,
      verifiedAt: null,
      dueDate: null,
      resolvedAt: null,
      createdAt: new Date('2026-12-27T08:00:00.000Z'),
      ...overrides,
    },
    categoryName: 'Vệ sinh môi trường',
    defaultAgencyId: 1,
    citizenName: 'Nguyễn Văn A',
    citizenPhone: '0901234567',
    assignedAgencyCode: null,
    assignedAgencyName: null,
    handledByName: null,
  };
}

const citizenUser: AuthUser = {
  id: 10,
  role: 'citizen',
  agencyId: null,
  managedWard: null,
};

const otherCitizenUser: AuthUser = {
  id: 20,
  role: 'citizen',
  agencyId: null,
  managedWard: null,
};

const dispatcherUser: AuthUser = {
  id: 99,
  role: 'dispatcher',
  agencyId: null,
  managedWard: null,
};

const agencyUser: AuthUser = {
  id: 50,
  role: 'agency',
  agencyId: 1,
  managedWard: null,
};

describe('ReportsService & ReportStatusPolicy', () => {
  const reportsRepoMock = {
    findManyPaginated: vi.fn(),
    findMyReportsPaginated: vi.fn(),
    findByIdWithRelations: vi.fn(),
    hasUserUpvoted: vi.fn(),
    findLogsByReportId: vi.fn(),
    findActiveGeoCandidates: vi.fn(),
    findUrbanAgencies: vi.fn(),
    findAllReportsForStats: vi.fn(),
    approveReport: vi.fn(),
    rejectReport: vi.fn(),
    verifyReport: vi.fn(),
    createReport: vi.fn(),
    updateReport: vi.fn(),
    cancelReport: vi.fn(),
    addUpvote: vi.fn(),
    removeUpvote: vi.fn(),
    rateReport: vi.fn(),
    reopenReport: vi.fn(),
  };

  const agenciesRepoMock = {
    findById: vi.fn(),
  };

  const geoServiceMock = {
    reverseGeocode: vi.fn(),
  };

  const categoriesRepoMock = {
    findByIdWithAgency: vi.fn(),
  };

  const policy = new ReportStatusPolicy();
  const service = new ReportsService(
    reportsRepoMock as unknown as ReportsRepository,
    policy,
    agenciesRepoMock as unknown as AgenciesRepository,
    geoServiceMock as unknown as GeoService,
    categoriesRepoMock as unknown as CategoriesRepository,
  );

  beforeEach(() => {
    vi.clearAllMocks();
    reportsRepoMock.findLogsByReportId.mockResolvedValue([]);
    reportsRepoMock.findActiveGeoCandidates.mockResolvedValue([]);
    reportsRepoMock.hasUserUpvoted.mockResolvedValue(false);
    geoServiceMock.reverseGeocode.mockResolvedValue({
      isWithinQuyNhon: true,
      lat: 13.7765,
      lng: 109.2233,
      wardName: 'Quy Nhơn',
      legacyWards: [],
      formattedArea: 'Phường Quy Nhơn, Khu vực Quy Nhơn',
      duplicateRadiusMeters: 50,
      nearbyDuplicates: [],
    });
    categoriesRepoMock.findByIdWithAgency.mockResolvedValue({
      id: 1,
      name: 'Vệ sinh môi trường',
      defaultAgencyId: 1,
      defaultAgency: null,
    });
  });

  it('computes haversine distance within expected range', () => {
    const dist = haversineDistanceMeters(13.7765, 109.2233, 13.7767, 109.2235);
    expect(dist).toBeGreaterThan(20);
    expect(dist).toBeLessThan(40);
  });

  it('detects duplicate reports within 50m radius', async () => {
    reportsRepoMock.findManyPaginated.mockResolvedValue({
      items: [createJoinedReport({ id: 1, lat: 13.7765, lng: 109.2233 })],
      total: 1,
    });
    reportsRepoMock.findActiveGeoCandidates.mockResolvedValue([
      {
        id: 1,
        title: 'Rác thải tồn đọng',
        address: '10 Nguyễn Huệ',
        status: 'PENDING',
        lat: 13.7765,
        lng: 109.2233,
        createdAt: new Date('2026-12-27T08:00:00.000Z'),
      },
      {
        id: 2,
        title: 'Rác bốc mùi gần đó',
        address: '12 Nguyễn Huệ',
        status: 'IN_PROGRESS',
        lat: 13.7766,
        lng: 109.2234,
        createdAt: new Date('2026-12-27T07:00:00.000Z'),
      },
      {
        id: 3,
        title: 'Sự cố ở xa',
        address: '100 An Dương Vương',
        status: 'PENDING',
        lat: 13.7600,
        lng: 109.2100,
        createdAt: new Date('2026-12-27T06:00:00.000Z'),
      },
    ]);

    const result = await service.list({ status: 'PENDING', page: 1, limit: 20 });
    expect(result.items[0].duplicateCount).toBe(1);
    expect(result.items[0].duplicateReports[0].id).toBe(2);
  });

  it('computes dashboard summary and 6-agency performance stats', async () => {
    reportsRepoMock.findUrbanAgencies.mockResolvedValue([
      {
        id: 1,
        code: 'ENV',
        name: 'Môi trường đô thị',
        hotline: '02563822111',
        isActive: true,
        createdAt: new Date(),
      },
      {
        id: 2,
        code: 'TRAFFIC',
        name: 'Giao thông',
        hotline: '02563822112',
        isActive: true,
        createdAt: new Date(),
      },
    ]);
    const pastDate = new Date('2026-01-01T00:00:00.000Z');
    const futureDate = new Date('2027-01-01T00:00:00.000Z');
    reportsRepoMock.findAllReportsForStats.mockResolvedValue([
      {
        id: 1,
        status: 'PENDING',
        reportType: 'URGENT',
        assignedAgencyId: null,
        dueDate: null,
        resolvedAt: null,
        lat: 13.7765,
        lng: 109.2233,
      },
      {
        id: 2,
        status: 'RESOLVED',
        reportType: 'NORMAL',
        assignedAgencyId: 1,
        dueDate: futureDate,
        resolvedAt: new Date('2026-12-20T00:00:00.000Z'),
        lat: 13.7765,
        lng: 109.2233,
      },
      {
        id: 3,
        status: 'IN_PROGRESS',
        reportType: 'NORMAL',
        assignedAgencyId: 1,
        dueDate: pastDate,
        resolvedAt: null,
        lat: 13.75,
        lng: 109.21,
      },
    ]);

    const dashboard = await service.getDashboard();
    expect(dashboard.summary.total).toBe(3);
    expect(dashboard.summary.pending).toBe(1);
    expect(dashboard.summary.urgentPending).toBe(1);
    expect(dashboard.summary.duplicateFlagged).toBe(1);
    expect(dashboard.summary.overdue).toBe(1);

    const envStat = dashboard.agencies.find((a) => a.code === 'ENV');
    expect(envStat?.totalAssigned).toBe(2);
    expect(envStat?.resolved).toBe(1);
    expect(envStat?.overdue).toBe(1);
    expect(envStat?.onTimeRate).toBe(100);
  });

  it('approves a pending report with valid agency and due date', async () => {
    reportsRepoMock.findByIdWithRelations
      .mockResolvedValueOnce(createJoinedReport({ status: 'PENDING' }))
      .mockResolvedValueOnce(
        createJoinedReport({ status: 'IN_PROGRESS', assignedAgencyId: 1 }),
      );
    agenciesRepoMock.findById.mockResolvedValue({ id: 1, code: 'ENV' });
    reportsRepoMock.approveReport.mockResolvedValue({ id: 1 });

    const res = await service.approve(
      1,
      {
        assignedAgencyId: 1,
        priority: 'HIGH',
        dueDate: '2026-12-31T17:00:00.000Z',
        note: 'Xử lý ngay',
      },
      99,
    );

    expect(res.status).toBe('IN_PROGRESS');
    expect(reportsRepoMock.approveReport).toHaveBeenCalledTimes(1);
  });

  it('throws when approving a missing report', async () => {
    reportsRepoMock.findByIdWithRelations.mockResolvedValue(null);
    await expect(
      service.approve(
        999,
        {
          assignedAgencyId: 1,
          priority: 'MEDIUM',
          dueDate: '2026-12-31T17:00:00.000Z',
        },
        99,
      ),
    ).rejects.toThrow(NotFoundException);
  });

  it('rejects a pending report with reject code', async () => {
    reportsRepoMock.findByIdWithRelations
      .mockResolvedValueOnce(createJoinedReport({ status: 'PENDING' }))
      .mockResolvedValueOnce(
        createJoinedReport({ status: 'REJECTED', rejectCode: 'SPAM' }),
      );
    reportsRepoMock.rejectReport.mockResolvedValue({ id: 1 });

    const res = await service.reject(
      1,
      { rejectCode: 'SPAM', rejectReason: 'Tin rác' },
      99,
    );

    expect(res.status).toBe('REJECTED');
    expect(reportsRepoMock.rejectReport).toHaveBeenCalledWith(1, {
      dispatcherId: 99,
      rejectCode: 'SPAM',
      rejectReason: 'Tin rác',
    });
  });

  it('requires a note when requesting rework during verification', async () => {
    reportsRepoMock.findByIdWithRelations.mockResolvedValue(
      createJoinedReport({ status: 'PENDING_VERIFICATION' }),
    );

    await expect(
      service.verify(1, { approved: false, note: '   ' }, 99),
    ).rejects.toThrow(BadRequestException);
  });

  it('approves verification and transitions to RESOLVED', async () => {
    reportsRepoMock.findByIdWithRelations
      .mockResolvedValueOnce(
        createJoinedReport({ status: 'PENDING_VERIFICATION' }),
      )
      .mockResolvedValueOnce(createJoinedReport({ status: 'RESOLVED' }));
    reportsRepoMock.verifyReport.mockResolvedValue({ id: 1 });

    const res = await service.verify(
      1,
      { approved: true, note: 'Đã sạch đẹp' },
      99,
    );
    expect(res.status).toBe('RESOLVED');
  });

  it('rejects invalid status transitions via policy', () => {
    expect(policy.canTransition('CLOSED', 'IN_PROGRESS')).toBe(false);
    expect(policy.canTransition('CLOSED', 'REOPENED')).toBe(false);
    expect(policy.canTransition('IN_PROGRESS', 'PENDING')).toBe(true);
    expect(policy.canTransition('IN_PROGRESS', 'CANCELLED')).toBe(true);
    expect(policy.canTransition('PENDING_VERIFICATION', 'RESOLVED')).toBe(true);
    expect(policy.canTransition('PENDING_VERIFICATION', 'IN_PROGRESS')).toBe(
      true,
    );
    expect(policy.canTransition('REJECTED', 'IN_PROGRESS')).toBe(false);
  });

  describe('Citizen create / listMyReports / update', () => {
    it('creates a PENDING report using GeoService wardName and thumbnail fallback', async () => {
      reportsRepoMock.createReport.mockResolvedValue({ id: 42 });
      reportsRepoMock.findByIdWithRelations.mockResolvedValue(
        createJoinedReport({
          id: 42,
          citizenId: citizenUser.id,
          wardName: 'Quy Nhơn',
          beforeImages: ['https://cdn.example.com/a.jpg'],
          thumbnailUrl: 'https://cdn.example.com/a.jpg',
        }),
      );

      const res = await service.create(
        {
          title: '  Rác thải tồn đọng  ',
          description: '  Rác trước số 10 Nguyễn Huệ  ',
          lat: 13.7765,
          lng: 109.2233,
          address: '  10 Nguyễn Huệ, Quy Nhơn  ',
          categoryId: 1,
          beforeImages: ['https://cdn.example.com/a.jpg'],
          isAnonymous: false,
        },
        citizenUser,
      );

      expect(geoServiceMock.reverseGeocode).toHaveBeenCalledWith({
        lat: 13.7765,
        lng: 109.2233,
        checkDuplicate: false,
      });
      expect(categoriesRepoMock.findByIdWithAgency).toHaveBeenCalledWith(1);
      expect(reportsRepoMock.createReport).toHaveBeenCalledWith(
        expect.objectContaining({
          citizenId: citizenUser.id,
          title: 'Rác thải tồn đọng',
          wardName: 'Quy Nhơn',
          thumbnailUrl: 'https://cdn.example.com/a.jpg',
        }),
      );
      expect(res.id).toBe(42);
      expect(res.status).toBe('PENDING');
    });

    it('rejects create when category does not exist', async () => {
      categoriesRepoMock.findByIdWithAgency.mockResolvedValue(null);

      await expect(
        service.create(
          {
            title: 'Rác thải',
            description: 'Mô tả',
            lat: 13.7765,
            lng: 109.2233,
            address: '10 Nguyễn Huệ',
            categoryId: 999,
          },
          citizenUser,
        ),
      ).rejects.toThrow(BadRequestException);
      expect(reportsRepoMock.createReport).not.toHaveBeenCalled();
    });

    it('lists current citizen reports with status filter and hasUpvoted', async () => {
      reportsRepoMock.findMyReportsPaginated.mockResolvedValue({
        items: [
          {
            ...createJoinedReport({
              id: 7,
              citizenId: citizenUser.id,
              status: 'RESOLVED',
              rating: 5,
              feedbackNote: 'Rất tốt',
            }),
            handledByName: 'Trần Văn B',
            hasUpvoted: true,
          },
        ],
        total: 1,
      });

      const res = await service.listMyReports(
        { status: 'RESOLVED', page: 1, limit: 10 },
        citizenUser,
      );

      expect(reportsRepoMock.findMyReportsPaginated).toHaveBeenCalledWith({
        citizenId: citizenUser.id,
        status: 'RESOLVED',
        page: 1,
        limit: 10,
      });
      expect(res.items[0].hasUpvoted).toBe(true);
      expect(res.items[0].rating).toBe(5);
      expect(res.items[0].handledByName).toBe('Trần Văn B');
      expect(res.meta).toEqual({ page: 1, limit: 10, total: 1, totalPages: 1 });
    });

    it('updates own PENDING report and re-validates coords/category when changed', async () => {
      reportsRepoMock.findByIdWithRelations
        .mockResolvedValueOnce(
          createJoinedReport({ id: 5, citizenId: citizenUser.id, status: 'PENDING' }),
        )
        .mockResolvedValueOnce(
          createJoinedReport({
            id: 5,
            citizenId: citizenUser.id,
            title: 'Đã cập nhật',
            wardName: 'Quy Nhơn',
          }),
        );
      reportsRepoMock.updateReport.mockResolvedValue({ id: 5 });

      const res = await service.update(
        5,
        { title: 'Đã cập nhật', lat: 13.78, categoryId: 1 },
        citizenUser,
      );

      expect(geoServiceMock.reverseGeocode).toHaveBeenCalledWith({
        lat: 13.78,
        lng: 109.2233,
        checkDuplicate: false,
      });
      expect(categoriesRepoMock.findByIdWithAgency).toHaveBeenCalledWith(1);
      expect(reportsRepoMock.updateReport).toHaveBeenCalledWith(5, {
        userId: citizenUser.id,
        patch: {
          title: 'Đã cập nhật',
          lat: 13.78,
          lng: 109.2233,
          wardName: 'Quy Nhơn',
          categoryId: 1,
        },
      });
      expect(res.title).toBe('Đã cập nhật');
    });

    it('rejects update by non-owner or when status is not PENDING', async () => {
      reportsRepoMock.findByIdWithRelations.mockResolvedValueOnce(
        createJoinedReport({ id: 5, citizenId: citizenUser.id, status: 'PENDING' }),
      );
      await expect(
        service.update(5, { title: 'Sửa trộm' }, otherCitizenUser),
      ).rejects.toThrow(ForbiddenException);

      reportsRepoMock.findByIdWithRelations.mockResolvedValueOnce(
        createJoinedReport({
          id: 5,
          citizenId: citizenUser.id,
          status: 'IN_PROGRESS',
        }),
      );
      await expect(
        service.update(5, { title: 'Sửa muộn' }, citizenUser),
      ).rejects.toThrow(BadRequestException);
    });
  });

  describe('Detail visibility & anonymity across roles', () => {
    it('allows dispatcher to view PENDING and unverified urgent reports with anonymity masked', async () => {
      reportsRepoMock.findByIdWithRelations.mockResolvedValue(
        createJoinedReport({
          status: 'PENDING',
          reportType: 'URGENT',
          urgentStatus: 'UNVERIFIED',
          isAnonymous: true,
        }),
      );

      const res = await service.findById(1, dispatcherUser);
      expect(res.citizenName).toBe('Ẩn danh');
      expect(res.citizenPhone).toBeNull();
    });

    it('enforces citizen visibility (own any status, public non-unverified-urgent, else 403)', async () => {
      // Own PENDING allowed
      reportsRepoMock.findByIdWithRelations.mockResolvedValueOnce(
        createJoinedReport({ citizenId: citizenUser.id, status: 'PENDING' }),
      );
      await expect(service.findById(1, citizenUser)).resolves.toBeDefined();

      // Other citizen PENDING denied
      reportsRepoMock.findByIdWithRelations.mockResolvedValueOnce(
        createJoinedReport({ citizenId: citizenUser.id, status: 'PENDING' }),
      );
      await expect(service.findById(1, otherCitizenUser)).rejects.toThrow(
        ForbiddenException,
      );

      // Other citizen unverified urgent IN_PROGRESS denied
      reportsRepoMock.findByIdWithRelations.mockResolvedValueOnce(
        createJoinedReport({
          citizenId: citizenUser.id,
          status: 'IN_PROGRESS',
          reportType: 'URGENT',
          urgentStatus: 'UNVERIFIED',
        }),
      );
      await expect(service.findById(1, otherCitizenUser)).rejects.toThrow(
        ForbiddenException,
      );

      // Public IN_PROGRESS allowed and anonymous masked + hasUpvoted returned
      reportsRepoMock.findByIdWithRelations.mockResolvedValueOnce(
        createJoinedReport({
          citizenId: citizenUser.id,
          status: 'IN_PROGRESS',
          isAnonymous: true,
        }),
      );
      reportsRepoMock.hasUserUpvoted.mockResolvedValueOnce(true);
      const res = await service.findById(1, otherCitizenUser);
      expect(res.citizenName).toBe('Ẩn danh');
      expect(res.citizenPhone).toBeNull();
      expect(res.hasUpvoted).toBe(true);
    });

    it('enforces agency visibility (assigned agency or public non-unverified-urgent, else 403)', async () => {
      // Assigned to own agency even if unverified urgent -> allowed
      reportsRepoMock.findByIdWithRelations.mockResolvedValueOnce(
        createJoinedReport({
          status: 'IN_PROGRESS',
          reportType: 'URGENT',
          urgentStatus: 'UNVERIFIED',
          assignedAgencyId: 1,
        }),
      );
      await expect(service.findById(1, agencyUser)).resolves.toBeDefined();

      // Public report assigned to another agency -> allowed
      reportsRepoMock.findByIdWithRelations.mockResolvedValueOnce(
        createJoinedReport({
          status: 'RESOLVED',
          assignedAgencyId: 2,
        }),
      );
      await expect(service.findById(1, agencyUser)).resolves.toBeDefined();

      // Unassigned PENDING -> 403
      reportsRepoMock.findByIdWithRelations.mockResolvedValueOnce(
        createJoinedReport({
          status: 'PENDING',
          assignedAgencyId: null,
        }),
      );
      await expect(service.findById(1, agencyUser)).rejects.toThrow(
        ForbiddenException,
      );
    });
  });

  describe('Cancel report', () => {
    it('cancels own PENDING report', async () => {
      reportsRepoMock.findByIdWithRelations
        .mockResolvedValueOnce(
          createJoinedReport({ citizenId: citizenUser.id, status: 'PENDING' }),
        )
        .mockResolvedValueOnce(
          createJoinedReport({ citizenId: citizenUser.id, status: 'CANCELLED' }),
        );
      reportsRepoMock.cancelReport.mockResolvedValue({ id: 1 });

      const res = await service.cancel(1, { note: 'Gửi nhầm' }, citizenUser);
      expect(res.status).toBe('CANCELLED');
      expect(reportsRepoMock.cancelReport).toHaveBeenCalledWith(1, {
        userId: citizenUser.id,
        note: 'Gửi nhầm',
      });
    });

    it('cancels own IN_PROGRESS URGENT report when not yet acknowledged', async () => {
      reportsRepoMock.findByIdWithRelations
        .mockResolvedValueOnce(
          createJoinedReport({
            citizenId: citizenUser.id,
            status: 'IN_PROGRESS',
            reportType: 'URGENT',
            urgentStatus: 'CONFIRMED',
            handledByUserId: null,
          }),
        )
        .mockResolvedValueOnce(
          createJoinedReport({ citizenId: citizenUser.id, status: 'CANCELLED' }),
        );
      reportsRepoMock.cancelReport.mockResolvedValue({ id: 1 });

      const res = await service.cancel(1, {}, citizenUser);
      expect(res.status).toBe('CANCELLED');
    });

    it('rejects cancelling acknowledged URGENT report or non-owner', async () => {
      reportsRepoMock.findByIdWithRelations.mockResolvedValueOnce(
        createJoinedReport({
          citizenId: citizenUser.id,
          status: 'IN_PROGRESS',
          reportType: 'URGENT',
          urgentStatus: 'CONFIRMED',
          handledByUserId: 50,
        }),
      );
      await expect(service.cancel(1, {}, citizenUser)).rejects.toThrow(
        BadRequestException,
      );

      reportsRepoMock.findByIdWithRelations.mockResolvedValueOnce(
        createJoinedReport({
          citizenId: citizenUser.id,
          status: 'IN_PROGRESS',
          reportType: 'NORMAL',
          handledByUserId: null,
        }),
      );
      await expect(service.cancel(1, {}, citizenUser)).rejects.toThrow(
        BadRequestException,
      );

      reportsRepoMock.findByIdWithRelations.mockResolvedValueOnce(
        createJoinedReport({ citizenId: citizenUser.id, status: 'PENDING' }),
      );
      await expect(service.cancel(1, {}, otherCitizenUser)).rejects.toThrow(
        ForbiddenException,
      );
    });
  });

  describe('Upvote & removeUpvote', () => {
    it('allows upvoting/removing on public report and rejects invalid statuses', async () => {
      reportsRepoMock.findByIdWithRelations.mockResolvedValueOnce(
        createJoinedReport({ status: 'IN_PROGRESS' }),
      );
      reportsRepoMock.addUpvote.mockResolvedValueOnce({
        reportId: 1,
        upvoteCount: 4,
        hasUpvoted: true,
      });
      await expect(service.upvote(1, otherCitizenUser)).resolves.toEqual({
        reportId: 1,
        upvoteCount: 4,
        hasUpvoted: true,
      });

      reportsRepoMock.findByIdWithRelations.mockResolvedValueOnce(
        createJoinedReport({ status: 'IN_PROGRESS' }),
      );
      reportsRepoMock.removeUpvote.mockResolvedValueOnce({
        reportId: 1,
        upvoteCount: 3,
        hasUpvoted: false,
      });
      await expect(service.removeUpvote(1, otherCitizenUser)).resolves.toEqual({
        reportId: 1,
        upvoteCount: 3,
        hasUpvoted: false,
      });

      for (const badOverrides of [
        { status: 'PENDING' as const },
        { status: 'REJECTED' as const },
        { status: 'CANCELLED' as const },
        {
          status: 'IN_PROGRESS' as const,
          reportType: 'URGENT' as const,
          urgentStatus: 'UNVERIFIED' as const,
        },
      ]) {
        reportsRepoMock.findByIdWithRelations.mockResolvedValueOnce(
          createJoinedReport(badOverrides),
        );
        await expect(service.upvote(1, otherCitizenUser)).rejects.toThrow(
          BadRequestException,
        );
      }
    });

    it('keeps upvoteCount unchanged on duplicate addUpvote or missing removeUpvote', async () => {
      const makeTx = (options: {
        inserted: unknown[];
        deleted: unknown[];
        count: number;
      }) => ({
        insert: vi.fn().mockReturnValue({
          values: vi.fn().mockReturnValue({
            onConflictDoNothing: vi.fn().mockReturnValue({
              returning: vi.fn().mockResolvedValue(options.inserted),
            }),
          }),
        }),
        delete: vi.fn().mockReturnValue({
          where: vi.fn().mockReturnValue({
            returning: vi.fn().mockResolvedValue(options.deleted),
          }),
        }),
        update: vi.fn().mockReturnValue({
          set: vi.fn().mockReturnValue({
            where: vi.fn().mockReturnValue({
              returning: vi
                .fn()
                .mockResolvedValue([{ upvoteCount: options.count }]),
            }),
          }),
        }),
        select: vi.fn().mockReturnValue({
          from: vi.fn().mockReturnValue({
            where: vi.fn().mockReturnValue({
              limit: vi
                .fn()
                .mockResolvedValue([{ upvoteCount: options.count }]),
            }),
          }),
        }),
      });

      const dupInsertTx = makeTx({ inserted: [], deleted: [], count: 5 });
      const repoDup = new ReportsRepository({
        db: { transaction: (fn: (tx: unknown) => unknown) => fn(dupInsertTx) },
      } as unknown as DatabaseService);
      await expect(repoDup.addUpvote(1, 20)).resolves.toEqual({
        reportId: 1,
        upvoteCount: 5,
        hasUpvoted: true,
      });
      expect(dupInsertTx.update).not.toHaveBeenCalled();

      const freshInsertTx = makeTx({
        inserted: [{ reportId: 1, userId: 20 }],
        deleted: [],
        count: 6,
      });
      const repoFresh = new ReportsRepository({
        db: {
          transaction: (fn: (tx: unknown) => unknown) => fn(freshInsertTx),
        },
      } as unknown as DatabaseService);
      await expect(repoFresh.addUpvote(1, 20)).resolves.toEqual({
        reportId: 1,
        upvoteCount: 6,
        hasUpvoted: true,
      });
      expect(freshInsertTx.update).toHaveBeenCalledTimes(1);

      const missingDeleteTx = makeTx({ inserted: [], deleted: [], count: 6 });
      const repoMissing = new ReportsRepository({
        db: {
          transaction: (fn: (tx: unknown) => unknown) => fn(missingDeleteTx),
        },
      } as unknown as DatabaseService);
      await expect(repoMissing.removeUpvote(1, 20)).resolves.toEqual({
        reportId: 1,
        upvoteCount: 6,
        hasUpvoted: false,
      });
      expect(missingDeleteTx.update).not.toHaveBeenCalled();
    });
  });

  describe('Rate & reopen report', () => {
    it('closes RESOLVED report on rating 3-5 and reopens on rating 1-2', async () => {
      reportsRepoMock.findByIdWithRelations
        .mockResolvedValueOnce(
          createJoinedReport({ citizenId: citizenUser.id, status: 'RESOLVED' }),
        )
        .mockResolvedValueOnce(
          createJoinedReport({
            citizenId: citizenUser.id,
            status: 'CLOSED',
            rating: 4,
          }),
        );
      reportsRepoMock.rateReport.mockResolvedValueOnce({ id: 1 });

      const closed = await service.rate(
        1,
        { rating: 4, feedbackNote: 'Khá tốt' },
        citizenUser,
      );
      expect(closed.status).toBe('CLOSED');
      expect(reportsRepoMock.rateReport).toHaveBeenCalledWith(1, {
        userId: citizenUser.id,
        rating: 4,
        feedbackNote: 'Khá tốt',
        nextStatus: 'CLOSED',
      });

      reportsRepoMock.findByIdWithRelations
        .mockResolvedValueOnce(
          createJoinedReport({ citizenId: citizenUser.id, status: 'RESOLVED' }),
        )
        .mockResolvedValueOnce(
          createJoinedReport({
            citizenId: citizenUser.id,
            status: 'REOPENED',
            rating: 2,
            progressPercent: 50,
          }),
        );
      reportsRepoMock.rateReport.mockResolvedValueOnce({ id: 1 });

      const reopened = await service.rate(
        1,
        { rating: 2, feedbackNote: 'Chưa dọn sạch' },
        citizenUser,
      );
      expect(reopened.status).toBe('REOPENED');
      expect(reportsRepoMock.rateReport).toHaveBeenLastCalledWith(1, {
        userId: citizenUser.id,
        rating: 2,
        feedbackNote: 'Chưa dọn sạch',
        nextStatus: 'REOPENED',
      });
    });

    it('reopens RESOLVED report with reason and images', async () => {
      reportsRepoMock.findByIdWithRelations
        .mockResolvedValueOnce(
          createJoinedReport({ citizenId: citizenUser.id, status: 'RESOLVED' }),
        )
        .mockResolvedValueOnce(
          createJoinedReport({
            citizenId: citizenUser.id,
            status: 'REOPENED',
            reopenReason: 'Rác lại chất đống',
            progressPercent: 50,
          }),
        );
      reportsRepoMock.reopenReport.mockResolvedValueOnce({ id: 1 });

      const res = await service.reopen(
        1,
        {
          reopenReason: 'Rác lại chất đống',
          reopenImages: ['https://cdn.example.com/reopen.jpg'],
        },
        citizenUser,
      );
      expect(res.status).toBe('REOPENED');
      expect(reportsRepoMock.reopenReport).toHaveBeenCalledWith(1, {
        userId: citizenUser.id,
        reopenReason: 'Rác lại chất đống',
        reopenImages: ['https://cdn.example.com/reopen.jpg'],
      });
    });

    it('rejects rate/reopen for non-owner or non-RESOLVED report', async () => {
      reportsRepoMock.findByIdWithRelations.mockResolvedValueOnce(
        createJoinedReport({ citizenId: citizenUser.id, status: 'RESOLVED' }),
      );
      await expect(
        service.rate(1, { rating: 5 }, otherCitizenUser),
      ).rejects.toThrow(ForbiddenException);

      reportsRepoMock.findByIdWithRelations.mockResolvedValueOnce(
        createJoinedReport({
          citizenId: citizenUser.id,
          status: 'IN_PROGRESS',
        }),
      );
      await expect(
        service.reopen(1, { reopenReason: 'Chưa xong' }, citizenUser),
      ).rejects.toThrow(BadRequestException);
    });
  });
});
