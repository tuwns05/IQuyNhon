import { BadRequestException, NotFoundException } from '@nestjs/common';
import type { AgenciesRepository } from '../agencies/agencies.repository.js';
import { ReportStatusPolicy } from './report-status.policy.js';
import type {
  JoinedReportRow,
  ReportsRepository,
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
  };
}

describe('ReportsService & ReportStatusPolicy', () => {
  const reportsRepoMock = {
    findManyPaginated: vi.fn(),
    findByIdWithRelations: vi.fn(),
    findLogsByReportId: vi.fn(),
    findActiveGeoCandidates: vi.fn(),
    findUrbanAgencies: vi.fn(),
    findAllReportsForStats: vi.fn(),
    approveReport: vi.fn(),
    rejectReport: vi.fn(),
    verifyReport: vi.fn(),
  };

  const agenciesRepoMock = {
    findById: vi.fn(),
  };

  const policy = new ReportStatusPolicy();
  const service = new ReportsService(
    reportsRepoMock as unknown as ReportsRepository,
    policy,
    agenciesRepoMock as unknown as AgenciesRepository,
  );

  beforeEach(() => {
    vi.clearAllMocks();
    reportsRepoMock.findLogsByReportId.mockResolvedValue([]);
    reportsRepoMock.findActiveGeoCandidates.mockResolvedValue([]);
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
    expect(policy.canTransition('PENDING_VERIFICATION', 'RESOLVED')).toBe(true);
    expect(policy.canTransition('PENDING_VERIFICATION', 'IN_PROGRESS')).toBe(
      true,
    );
    expect(policy.canTransition('REJECTED', 'IN_PROGRESS')).toBe(false);
  });
});
