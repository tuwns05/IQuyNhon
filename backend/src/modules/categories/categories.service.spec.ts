import {
  BadRequestException,
  ConflictException,
  NotFoundException,
} from '@nestjs/common';
import type { AgenciesRepository } from '../agencies/agencies.repository.js';
import type { CategoriesRepository } from './categories.repository.js';
import { CategoriesService } from './categories.service.js';

describe('CategoriesService', () => {
  const categoriesRepoMock = {
    findAllWithAgency: vi.fn(),
    findByIdWithAgency: vi.fn(),
    findByName: vi.fn(),
    create: vi.fn(),
    update: vi.fn(),
  };

  const agenciesRepoMock = {
    findById: vi.fn(),
  };

  const service = new CategoriesService(
    categoriesRepoMock as unknown as CategoriesRepository,
    agenciesRepoMock as unknown as AgenciesRepository,
  );

  beforeEach(() => {
    vi.clearAllMocks();
  });

  it('rejects duplicate category name with 409', async () => {
    categoriesRepoMock.findByName.mockResolvedValue({
      id: 1,
      name: 'Cây xanh đô thị',
      defaultAgencyId: 5,
    });

    await expect(service.create({ name: 'Cây xanh đô thị' })).rejects.toThrow(
      ConflictException,
    );
  });

  it('rejects unknown defaultAgencyId with 400', async () => {
    categoriesRepoMock.findByName.mockResolvedValue(null);
    agenciesRepoMock.findById.mockResolvedValue(null);

    await expect(
      service.create({ name: 'Hạ tầng số', defaultAgencyId: 999 }),
    ).rejects.toThrow(BadRequestException);
  });

  it('allows updating defaultAgencyId to explicit null', async () => {
    categoriesRepoMock.findByIdWithAgency
      .mockResolvedValueOnce({
        id: 1,
        name: 'Vấn đề khác',
        defaultAgencyId: 2,
        defaultAgency: { id: 2, code: 'TRAFFIC', name: 'Giao thông' },
      })
      .mockResolvedValueOnce({
        id: 1,
        name: 'Vấn đề khác',
        defaultAgencyId: null,
        defaultAgency: null,
      });
    categoriesRepoMock.update.mockResolvedValue({
      id: 1,
      name: 'Vấn đề khác',
      defaultAgencyId: null,
    });

    const result = await service.update(1, { defaultAgencyId: null });
    expect(categoriesRepoMock.update).toHaveBeenCalledWith(1, {
      defaultAgencyId: null,
    });
    expect(result.defaultAgency).toBeNull();
  });

  it('throws NotFoundException when updating missing category', async () => {
    categoriesRepoMock.findByIdWithAgency.mockResolvedValue(null);
    await expect(service.update(999, { name: 'Mới' })).rejects.toThrow(
      NotFoundException,
    );
  });
});
