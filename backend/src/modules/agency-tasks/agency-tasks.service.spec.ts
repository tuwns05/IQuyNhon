import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  NotFoundException,
} from '@nestjs/common';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { AuthUser } from '../../common/types/auth-user.interface.js';
import { ReportStatusPolicy } from '../reports/report-status.policy.js';
import type {
  AgencyTasksRepository,
  JoinedAgencyTaskRow,
} from './agency-tasks.repository.js';
import { AgencyTasksService } from './agency-tasks.service.js';

const OFFICER: AuthUser = {
  id: 20,
  role: 'agency',
  agencyId: 1,
  managedWard: null,
};

const OTHER_AGENCY_OFFICER: AuthUser = {
  id: 21,
  role: 'agency',
  agencyId: 2,
  managedWard: null,
};

const OFFICER_NO_AGENCY: AuthUser = {
  id: 22,
  role: 'agency',
  agencyId: null,
  managedWard: null,
};

function createJoinedTask(
  overrides: Partial<JoinedAgencyTaskRow['report']> = {},
  rowOverrides: Partial<Omit<JoinedAgencyTaskRow, 'report'>> = {},
): JoinedAgencyTaskRow {
  return {
    report: {
      id: 101,
      title: 'Ngập nước đường Nguyễn Tất Thành',
      description: 'Nước ngập sâu 30cm sau mưa lớn',
      lat: 13.7765,
      lng: 109.2233,
      address: '50 Nguyễn Tất Thành, Quy Nhơn',
      wardName: 'Lý Thường Kiệt',
      beforeImages: ['https://cdn.example.com/before.jpg'],
      afterImages: null,
      thumbnailUrl: 'https://cdn.example.com/thumb.jpg',
      isAnonymous: false,
      status: 'IN_PROGRESS',
      priority: 'HIGH',
      progressPercent: 0,
      upvoteCount: 5,
      rejectCode: null,
      rejectReason: null,
      rating: null,
      feedbackNote: null,
      reopenReason: null,
      reopenImages: null,
      reportType: 'NORMAL',
      urgentStatus: null,
      categoryId: 2,
      emergencyTypeId: null,
      emergencyEventId: null,
      citizenId: 10,
      dispatcherId: 1,
      assignedAgencyId: 1,
      handledByUserId: null,
      startedAt: null,
      verifiedAt: null,
      dueDate: new Date('2027-01-05T10:00:00.000Z'),
      resolvedAt: null,
      createdAt: new Date('2026-12-30T08:00:00.000Z'),
      ...overrides,
    },
    categoryName: 'Thoát nước',
    citizenName: 'Trần Thị B',
    citizenPhone: '0912345678',
    assignedAgencyCode: 'WATER',
    assignedAgencyName: 'Cấp thoát nước',
    handledByName: null,
    ...rowOverrides,
  };
}

describe('AgencyTasksService', () => {
  const repoMock = {
    findTasksPaginated: vi.fn(),
    getAgencyTaskSummary: vi.fn(),
    findByIdWithRelations: vi.fn(),
    acknowledgeTask: vi.fn(),
    updateTaskProgress: vi.fn(),
    submitResolution: vi.fn(),
    returnTask: vi.fn(),
  };

  const policy = new ReportStatusPolicy();
  const service = new AgencyTasksService(
    repoMock as unknown as AgencyTasksRepository,
    policy,
  );

  beforeEach(() => {
    vi.clearAllMocks();
  });

  describe('listTasks', () => {
    it('rejects with ForbiddenException when officer has null agencyId', async () => {
      await expect(
        service.listTasks(OFFICER_NO_AGENCY, { page: 1, limit: 20 }),
      ).rejects.toThrow(ForbiddenException);
      expect(repoMock.findTasksPaginated).not.toHaveBeenCalled();
    });

    it('returns paginated tasks with summary and masks anonymous citizen info', async () => {
      repoMock.findTasksPaginated.mockResolvedValue({
        items: [
          createJoinedTask({ id: 1, isAnonymous: true }),
          createJoinedTask({ id: 2, isAnonymous: false }),
        ],
        total: 2,
      });
      repoMock.getAgencyTaskSummary.mockResolvedValue({
        total: 2,
        unacknowledged: 1,
        inProgress: 2,
        pendingVerification: 0,
        overdue: 0,
      });

      const result = await service.listTasks(OFFICER, {
        priority: 'HIGH',
        search: '  ngập nước  ',
        page: 1,
        limit: 10,
      });

      expect(repoMock.findTasksPaginated).toHaveBeenCalledWith({
        agencyId: 1,
        status: undefined,
        priority: 'HIGH',
        search: 'ngập nước',
        page: 1,
        limit: 10,
      });
      expect(repoMock.getAgencyTaskSummary).toHaveBeenCalledWith(1);
      expect(result.meta).toEqual({
        page: 1,
        limit: 10,
        total: 2,
        totalPages: 1,
      });
      expect(result.summary.unacknowledged).toBe(1);
      expect(result.items[0].citizenName).toBe('Ẩn danh');
      expect(result.items[0].citizenPhone).toBeNull();
      expect(result.items[0].afterImages).toEqual([]);
      expect(result.items[1].citizenName).toBe('Trần Thị B');
      expect(result.items[1].citizenPhone).toBe('0912345678');
    });
  });

  describe('acknowledge', () => {
    it('acknowledges an unacknowledged IN_PROGRESS task', async () => {
      repoMock.findByIdWithRelations
        .mockResolvedValueOnce(createJoinedTask({ handledByUserId: null }))
        .mockResolvedValueOnce(
          createJoinedTask(
            {
              handledByUserId: OFFICER.id,
              startedAt: new Date('2026-12-31T08:00:00.000Z'),
            },
            { handledByName: 'Cán bộ A' },
          ),
        );
      repoMock.acknowledgeTask.mockResolvedValue({ id: 101 });

      const result = await service.acknowledge(101, OFFICER);

      expect(repoMock.acknowledgeTask).toHaveBeenCalledWith(
        101,
        expect.objectContaining({
          officerId: OFFICER.id,
          startedAt: expect.any(Date),
        }),
      );
      expect(result.handledByUserId).toBe(OFFICER.id);
      expect(result.handledByName).toBe('Cán bộ A');
    });

    it('allows same officer to re-acknowledge and preserves existing startedAt', async () => {
      const existingStart = new Date('2026-12-30T09:00:00.000Z');
      repoMock.findByIdWithRelations
        .mockResolvedValueOnce(
          createJoinedTask({
            handledByUserId: OFFICER.id,
            startedAt: existingStart,
          }),
        )
        .mockResolvedValueOnce(
          createJoinedTask({
            handledByUserId: OFFICER.id,
            startedAt: existingStart,
          }),
        );
      repoMock.acknowledgeTask.mockResolvedValue({ id: 101 });

      await service.acknowledge(101, OFFICER);

      expect(repoMock.acknowledgeTask).toHaveBeenCalledWith(101, {
        officerId: OFFICER.id,
        startedAt: existingStart,
      });
    });

    it('throws NotFoundException when task does not exist', async () => {
      repoMock.findByIdWithRelations.mockResolvedValue(null);
      await expect(service.acknowledge(999, OFFICER)).rejects.toThrow(
        NotFoundException,
      );
    });

    it('throws ForbiddenException when task is unassigned', async () => {
      repoMock.findByIdWithRelations.mockResolvedValue(
        createJoinedTask({ assignedAgencyId: null }),
      );
      await expect(service.acknowledge(101, OFFICER)).rejects.toThrow(
        ForbiddenException,
      );
    });

    it('throws ForbiddenException when task belongs to another agency', async () => {
      repoMock.findByIdWithRelations.mockResolvedValue(
        createJoinedTask({ assignedAgencyId: 1 }),
      );
      await expect(
        service.acknowledge(101, OTHER_AGENCY_OFFICER),
      ).rejects.toThrow(ForbiddenException);
    });

    it('throws ForbiddenException when officer has null agencyId', async () => {
      repoMock.findByIdWithRelations.mockResolvedValue(
        createJoinedTask({ assignedAgencyId: 1 }),
      );
      await expect(service.acknowledge(101, OFFICER_NO_AGENCY)).rejects.toThrow(
        ForbiddenException,
      );
    });

    it('throws BadRequestException when task status is not IN_PROGRESS', async () => {
      repoMock.findByIdWithRelations.mockResolvedValue(
        createJoinedTask({ status: 'PENDING_VERIFICATION' }),
      );
      await expect(service.acknowledge(101, OFFICER)).rejects.toThrow(
        BadRequestException,
      );
    });

    it('throws ConflictException when task is already acknowledged by another officer', async () => {
      repoMock.findByIdWithRelations.mockResolvedValue(
        createJoinedTask({ handledByUserId: 99 }),
      );
      await expect(service.acknowledge(101, OFFICER)).rejects.toThrow(
        ConflictException,
      );
      expect(repoMock.acknowledgeTask).not.toHaveBeenCalled();
    });
  });

  describe('updateProgress', () => {
    it('updates progress and fills handledByUserId/startedAt when missing', async () => {
      repoMock.findByIdWithRelations
        .mockResolvedValueOnce(
          createJoinedTask({
            status: 'IN_PROGRESS',
            handledByUserId: null,
            startedAt: null,
          }),
        )
        .mockResolvedValueOnce(
          createJoinedTask({
            status: 'IN_PROGRESS',
            progressPercent: 60,
            handledByUserId: OFFICER.id,
          }),
        );
      repoMock.updateTaskProgress.mockResolvedValue({ id: 101 });

      const result = await service.updateProgress(
        101,
        { progressPercent: 60, note: 'Đang khơi thông cống' },
        OFFICER,
      );

      expect(repoMock.updateTaskProgress).toHaveBeenCalledWith(
        101,
        expect.objectContaining({
          officerId: OFFICER.id,
          progressPercent: 60,
          handledByUserId: OFFICER.id,
          startedAt: expect.any(Date),
          note: 'Đang khơi thông cống',
        }),
      );
      expect(result.progressPercent).toBe(60);
    });

    it('rejects wrong agency with ForbiddenException', async () => {
      repoMock.findByIdWithRelations.mockResolvedValue(
        createJoinedTask({ assignedAgencyId: 1 }),
      );
      await expect(
        service.updateProgress(101, { progressPercent: 50 }, OTHER_AGENCY_OFFICER),
      ).rejects.toThrow(ForbiddenException);
    });

    it('rejects non-IN_PROGRESS status with BadRequestException', async () => {
      repoMock.findByIdWithRelations.mockResolvedValue(
        createJoinedTask({ status: 'RESOLVED' }),
      );
      await expect(
        service.updateProgress(101, { progressPercent: 50 }, OFFICER),
      ).rejects.toThrow(BadRequestException);
    });
  });

  describe('submitResolution', () => {
    it('submits afterImages and transitions to PENDING_VERIFICATION', async () => {
      const existingStart = new Date('2026-12-30T10:00:00.000Z');
      repoMock.findByIdWithRelations
        .mockResolvedValueOnce(
          createJoinedTask({
            status: 'IN_PROGRESS',
            handledByUserId: 55,
            startedAt: existingStart,
          }),
        )
        .mockResolvedValueOnce(
          createJoinedTask({
            status: 'PENDING_VERIFICATION',
            progressPercent: 100,
            afterImages: ['https://cdn.example.com/after-1.jpg'],
            handledByUserId: 55,
            startedAt: existingStart,
          }),
        );
      repoMock.submitResolution.mockResolvedValue({ id: 101 });

      const result = await service.submitResolution(
        101,
        {
          afterImages: ['  https://cdn.example.com/after-1.jpg  '],
          note: 'Đã xử lý xong',
        },
        OFFICER,
      );

      expect(repoMock.submitResolution).toHaveBeenCalledWith(101, {
        officerId: OFFICER.id,
        afterImages: ['https://cdn.example.com/after-1.jpg'],
        handledByUserId: 55,
        startedAt: existingStart,
        note: 'Đã xử lý xong',
      });
      expect(result.status).toBe('PENDING_VERIFICATION');
      expect(result.progressPercent).toBe(100);
    });

    it('rejects empty afterImages with BadRequestException', async () => {
      repoMock.findByIdWithRelations.mockResolvedValue(
        createJoinedTask({ status: 'IN_PROGRESS' }),
      );
      await expect(
        service.submitResolution(101, { afterImages: [] }, OFFICER),
      ).rejects.toThrow(BadRequestException);

      await expect(
        service.submitResolution(101, { afterImages: ['   '] }, OFFICER),
      ).rejects.toThrow(BadRequestException);
      expect(repoMock.submitResolution).not.toHaveBeenCalled();
    });

    it('rejects invalid status transition with BadRequestException', async () => {
      repoMock.findByIdWithRelations.mockResolvedValue(
        createJoinedTask({ status: 'RESOLVED' }),
      );
      await expect(
        service.submitResolution(
          101,
          { afterImages: ['https://cdn.example.com/after.jpg'] },
          OFFICER,
        ),
      ).rejects.toThrow(BadRequestException);
    });

    it('rejects wrong agency with ForbiddenException', async () => {
      repoMock.findByIdWithRelations.mockResolvedValue(
        createJoinedTask({ assignedAgencyId: 1 }),
      );
      await expect(
        service.submitResolution(
          101,
          { afterImages: ['https://cdn.example.com/after.jpg'] },
          OTHER_AGENCY_OFFICER,
        ),
      ).rejects.toThrow(ForbiddenException);
    });
  });

  describe('returnTask', () => {
    it('returns an IN_PROGRESS task back to PENDING', async () => {
      repoMock.findByIdWithRelations.mockResolvedValue(
        createJoinedTask({ status: 'IN_PROGRESS' }),
      );
      repoMock.returnTask.mockResolvedValue({ id: 101, status: 'PENDING' });

      const result = await service.returnTask(
        101,
        { reason: '  Thuộc phạm vi đơn vị điện chiếu sáng  ' },
        OFFICER,
      );

      expect(repoMock.returnTask).toHaveBeenCalledWith(101, {
        officerId: OFFICER.id,
        reason: 'Thuộc phạm vi đơn vị điện chiếu sáng',
      });
      expect(result).toEqual({
        id: 101,
        status: 'PENDING',
        returned: true,
      });
    });

    it('rejects short reason with BadRequestException', async () => {
      repoMock.findByIdWithRelations.mockResolvedValue(
        createJoinedTask({ status: 'IN_PROGRESS' }),
      );
      await expect(
        service.returnTask(101, { reason: '   ' }, OFFICER),
      ).rejects.toThrow(BadRequestException);
    });

    it('rejects invalid transition with BadRequestException', async () => {
      repoMock.findByIdWithRelations.mockResolvedValue(
        createJoinedTask({ status: 'PENDING_VERIFICATION' }),
      );
      await expect(
        service.returnTask(
          101,
          { reason: 'Không đúng chức năng nhiệm vụ' },
          OFFICER,
        ),
      ).rejects.toThrow(BadRequestException);
    });

    it('rejects wrong agency with ForbiddenException', async () => {
      repoMock.findByIdWithRelations.mockResolvedValue(
        createJoinedTask({ assignedAgencyId: 1 }),
      );
      await expect(
        service.returnTask(
          101,
          { reason: 'Không đúng chức năng nhiệm vụ' },
          OTHER_AGENCY_OFFICER,
        ),
      ).rejects.toThrow(ForbiddenException);
    });
  });
});
