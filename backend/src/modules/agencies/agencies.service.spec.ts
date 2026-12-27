import { NotFoundException } from '@nestjs/common';
import type { AgencyRow } from '../../database/schema/index.js';
import type { AgenciesRepository } from './agencies.repository.js';
import { AgenciesService } from './agencies.service.js';

function createAgency(overrides: Partial<AgencyRow> = {}): AgencyRow {
  return {
    id: 1,
    code: 'ENV',
    name: 'Môi trường đô thị',
    hotline: '02563822111',
    isActive: true,
    createdAt: new Date('2026-12-27T00:00:00.000Z'),
    ...overrides,
  };
}

describe('AgenciesService', () => {
  const repositoryMock = {
    findActive: vi.fn(),
    findAll: vi.fn(),
    findById: vi.fn(),
    update: vi.fn(),
  };

  const service = new AgenciesService(
    repositoryMock as unknown as AgenciesRepository,
  );

  beforeEach(() => {
    vi.clearAllMocks();
  });

  it('lists only active agencies on public endpoint', async () => {
    repositoryMock.findActive.mockResolvedValue([createAgency()]);
    const result = await service.listActive();
    expect(result).toHaveLength(1);
    expect(repositoryMock.findActive).toHaveBeenCalledTimes(1);
  });

  it('passes explicit isActive boolean filter to manage query', async () => {
    repositoryMock.findAll.mockResolvedValue([
      createAgency({ isActive: false }),
    ]);
    await service.listManage({ isActive: false });
    expect(repositoryMock.findAll).toHaveBeenCalledWith(false);
  });

  it('throws NotFoundException when agency does not exist', async () => {
    repositoryMock.findById.mockResolvedValue(null);
    await expect(service.findById(999)).rejects.toThrow(NotFoundException);
  });

  it('updates name, hotline, and isActive without altering code', async () => {
    repositoryMock.update.mockResolvedValue(
      createAgency({ name: 'Môi trường & Đô thị', isActive: false }),
    );
    const updated = await service.update(1, {
      name: 'Môi trường & Đô thị',
      isActive: false,
    });
    expect(updated.isActive).toBe(false);
    expect(repositoryMock.update).toHaveBeenCalledWith(1, {
      name: 'Môi trường & Đô thị',
      isActive: false,
    });
  });
});
