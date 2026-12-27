import {
  BadRequestException,
  ConflictException,
  NotFoundException,
} from '@nestjs/common';
import type { UserRow } from '../../database/schema/index.js';
import type { AgenciesRepository } from '../agencies/agencies.repository.js';
import type { UsersRepository } from './users.repository.js';
import { UsersService } from './users.service.js';

function createUser(overrides: Partial<UserRow> = {}): UserRow {
  return {
    id: 2,
    fullName: 'Cán bộ Môi trường',
    phone: '0900000002',
    email: 'env.staff@iquynhon.vn',
    passwordHash: 'secret-hash',
    role: 'agency',
    agencyId: 1,
    managedWard: 'Quy Nhơn',
    homeWard: 'Quy Nhơn',
    phoneVerifiedAt: null,
    urgentBlockedUntil: null,
    isActive: true,
    fcmToken: null,
    createdAt: new Date('2026-12-27T00:00:00.000Z'),
    ...overrides,
  };
}

describe('UsersService', () => {
  const usersRepoMock = {
    findManyPaginated: vi.fn(),
    findByIdWithAgency: vi.fn(),
    findByPhoneOrEmail: vi.fn(),
    create: vi.fn(),
    update: vi.fn(),
    updateAndRevokeTokens: vi.fn(),
  };

  const agenciesRepoMock = {
    findById: vi.fn(),
  };

  const service = new UsersService(
    usersRepoMock as unknown as UsersRepository,
    agenciesRepoMock as unknown as AgenciesRepository,
  );

  beforeEach(() => {
    vi.clearAllMocks();
  });

  it('rejects create when role is agency and agencyId is missing', async () => {
    await expect(
      service.create({
        fullName: 'Cán bộ mới',
        email: 'new.staff@iquynhon.vn',
        password: 'Password@123',
        role: 'agency',
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('rejects create on duplicate email or phone with 409', async () => {
    agenciesRepoMock.findById.mockResolvedValue({
      id: 1,
      code: 'ENV',
      name: 'Môi trường đô thị',
      hotline: null,
      isActive: true,
      createdAt: new Date(),
    });
    usersRepoMock.findByPhoneOrEmail.mockResolvedValue(createUser());

    await expect(
      service.create({
        fullName: 'Cán bộ trùng',
        email: 'env.staff@iquynhon.vn',
        password: 'Password@123',
        role: 'agency',
        agencyId: 1,
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('prevents dispatcher from deactivating themselves', async () => {
    await expect(
      service.updateByAdmin(1, { isActive: false }, 1),
    ).rejects.toThrow(BadRequestException);
  });

  it('prevents dispatcher from demoting themselves', async () => {
    await expect(
      service.updateByAdmin(1, { role: 'citizen' }, 1),
    ).rejects.toThrow(BadRequestException);
  });

  it('revokes refresh tokens when deactivating another user and omits passwordHash', async () => {
    const existing = createUser({ id: 2, isActive: true });
    usersRepoMock.findByIdWithAgency
      .mockResolvedValueOnce({
        user: existing,
        agency: { id: 1, code: 'ENV', name: 'Môi trường đô thị' },
      })
      .mockResolvedValueOnce({
        user: createUser({ id: 2, isActive: false }),
        agency: { id: 1, code: 'ENV', name: 'Môi trường đô thị' },
      });

    const result = await service.updateByAdmin(2, { isActive: false }, 1);

    expect(usersRepoMock.updateAndRevokeTokens).toHaveBeenCalledWith(2, {
      isActive: false,
    });
    expect(result.isActive).toBe(false);
    expect('passwordHash' in result).toBe(false);
  });

  it('throws NotFoundException when user does not exist', async () => {
    usersRepoMock.findByIdWithAgency.mockResolvedValue(null);
    await expect(service.findById(999)).rejects.toThrow(NotFoundException);
  });
});
