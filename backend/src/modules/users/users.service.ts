import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import bcrypt from 'bcryptjs';
import { AgenciesRepository } from '../agencies/agencies.repository.js';
import { normalizeEmail, normalizePhone } from '../auth/utils/identifier.util.js';
import {
  toUserPublicProfile,
  type UserPublicProfile,
} from '../auth/utils/user-serializer.util.js';
import type { CreateUserDto } from './dto/create-user.dto.js';
import type { ListUsersQueryDto } from './dto/list-users-query.dto.js';
import type { UpdateMyProfileDto } from './dto/update-my-profile.dto.js';
import type { UpdateUserDto } from './dto/update-user.dto.js';
import { UsersRepository, type UpdateUserData } from './users.repository.js';

export interface PaginatedUsersResponse {
  items: UserPublicProfile[];
  meta: {
    page: number;
    limit: number;
    total: number;
    totalPages: number;
  };
}

const BCRYPT_ROUNDS = 10;

@Injectable()
export class UsersService {
  constructor(
    private readonly usersRepository: UsersRepository,
    private readonly agenciesRepository: AgenciesRepository,
  ) {}

  async list(query: ListUsersQueryDto): Promise<PaginatedUsersResponse> {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const { items, total } = await this.usersRepository.findManyPaginated({
      role: query.role,
      agencyId: query.agencyId,
      isActive: query.isActive,
      search: query.search?.trim() || undefined,
      page,
      limit,
    });

    return {
      items: items.map((entry) =>
        toUserPublicProfile(entry.user, entry.agency),
      ),
      meta: {
        page,
        limit,
        total,
        totalPages: Math.max(1, Math.ceil(total / limit)),
      },
    };
  }

  async findById(id: number): Promise<UserPublicProfile> {
    const record = await this.usersRepository.findByIdWithAgency(id);
    if (!record) {
      throw new NotFoundException(`User ${id} not found`);
    }
    return toUserPublicProfile(record.user, record.agency);
  }

  async create(dto: CreateUserDto): Promise<UserPublicProfile> {
    const phone = dto.phone ? normalizePhone(dto.phone) : null;
    const email = dto.email ? normalizeEmail(dto.email) : null;

    if (!phone && !email) {
      throw new BadRequestException('Either phone or email is required');
    }

    let agencyId: number | null = null;
    if (dto.role === 'agency') {
      if (!dto.agencyId) {
        throw new BadRequestException(
          'agencyId is required when role is agency',
        );
      }
      const agency = await this.agenciesRepository.findById(dto.agencyId);
      if (!agency) {
        throw new BadRequestException(`Agency ${dto.agencyId} not found`);
      }
      agencyId = dto.agencyId;
    }

    const existing = await this.usersRepository.findByPhoneOrEmail(
      phone,
      email,
    );
    if (existing) {
      throw new ConflictException('Phone or email is already registered');
    }

    const passwordHash = await bcrypt.hash(dto.password, BCRYPT_ROUNDS);
    const created = await this.usersRepository.create({
      fullName: dto.fullName.trim(),
      phone,
      email,
      passwordHash,
      role: dto.role,
      agencyId,
      managedWard: dto.managedWard ?? null,
      homeWard: null,
      isActive: true,
    });

    const hydrated = await this.usersRepository.findByIdWithAgency(created.id);
    return hydrated
      ? toUserPublicProfile(hydrated.user, hydrated.agency)
      : toUserPublicProfile(created, null);
  }

  async updateMyProfile(
    userId: number,
    dto: UpdateMyProfileDto,
  ): Promise<UserPublicProfile> {
    const data: UpdateUserData = {};
    if (dto.fullName !== undefined) {
      data.fullName = dto.fullName.trim();
    }
    if (dto.homeWard !== undefined) {
      data.homeWard = dto.homeWard;
    }
    if (dto.fcmToken !== undefined) {
      data.fcmToken = dto.fcmToken;
    }

    if (Object.keys(data).length > 0) {
      const updated = await this.usersRepository.update(userId, data);
      if (!updated) {
        throw new NotFoundException(`User ${userId} not found`);
      }
    }

    return this.findById(userId);
  }

  async updateByAdmin(
    id: number,
    dto: UpdateUserDto,
    actorUserId: number,
  ): Promise<UserPublicProfile> {
    if (id === actorUserId && dto.isActive === false) {
      throw new BadRequestException('You cannot deactivate your own account');
    }
    if (id === actorUserId && dto.role && dto.role !== 'dispatcher') {
      throw new BadRequestException('You cannot demote your own role');
    }

    const existing = await this.usersRepository.findByIdWithAgency(id);
    if (!existing) {
      throw new NotFoundException(`User ${id} not found`);
    }

    const targetRole = dto.role ?? existing.user.role;
    let targetAgencyId: number | null =
      dto.agencyId !== undefined ? dto.agencyId : existing.user.agencyId;

    if (targetRole === 'agency') {
      if (!targetAgencyId) {
        throw new BadRequestException(
          'agencyId is required when role is agency',
        );
      }
      const agency = await this.agenciesRepository.findById(targetAgencyId);
      if (!agency) {
        throw new BadRequestException(`Agency ${targetAgencyId} not found`);
      }
    } else {
      targetAgencyId = null;
    }

    const data: UpdateUserData = {};
    if (dto.fullName !== undefined) {
      data.fullName = dto.fullName.trim();
    }
    if (dto.role !== undefined) {
      data.role = dto.role;
    }
    if (dto.role !== undefined || dto.agencyId !== undefined) {
      data.agencyId = targetAgencyId;
    }
    if (dto.managedWard !== undefined) {
      data.managedWard = dto.managedWard;
    }
    if (dto.homeWard !== undefined) {
      data.homeWard = dto.homeWard;
    }
    if (dto.isActive !== undefined) {
      data.isActive = dto.isActive;
    }

    const shouldRevokeTokens =
      dto.isActive === false && existing.user.isActive === true;

    if (Object.keys(data).length > 0) {
      if (shouldRevokeTokens) {
        await this.usersRepository.updateAndRevokeTokens(id, data);
      } else {
        await this.usersRepository.update(id, data);
      }
    }

    return this.findById(id);
  }
}
