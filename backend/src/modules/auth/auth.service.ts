import { randomUUID } from 'node:crypto';
import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import bcrypt from 'bcryptjs';
import type { UserRow } from '../../database/schema/index.js';
import { AuthRepository } from './auth.repository.js';
import type { ChangePasswordDto } from './dto/change-password.dto.js';
import type { LoginDto } from './dto/login.dto.js';
import type { LogoutDto } from './dto/logout.dto.js';
import type { RefreshTokenDto } from './dto/refresh-token.dto.js';
import type { RegisterDto } from './dto/register.dto.js';
import { TokenService } from './token.service.js';
import {
  hashRefreshToken,
  isEmailIdentifier,
  normalizeEmail,
  normalizePhone,
} from './utils/identifier.util.js';
import {
  toUserPublicProfile,
  type AgencySummary,
  type UserPublicProfile,
} from './utils/user-serializer.util.js';

export interface AuthTokenResponse {
  accessToken: string;
  refreshToken: string;
  expiresIn: number;
  user: UserPublicProfile;
}

const BCRYPT_ROUNDS = 10;

@Injectable()
export class AuthService {
  constructor(
    private readonly authRepository: AuthRepository,
    private readonly tokenService: TokenService,
  ) {}

  async register(dto: RegisterDto): Promise<AuthTokenResponse> {
    const phone = dto.phone ? normalizePhone(dto.phone) : null;
    const email = dto.email ? normalizeEmail(dto.email) : null;

    if (!phone && !email) {
      throw new BadRequestException('Either phone or email is required');
    }

    const existing = await this.authRepository.findUserByPhoneOrEmail(
      phone,
      email,
    );
    if (existing) {
      throw new ConflictException('Phone or email is already registered');
    }

    const passwordHash = await bcrypt.hash(dto.password, BCRYPT_ROUNDS);
    const createdUser = await this.authRepository.createUser({
      fullName: dto.fullName.trim(),
      phone,
      email,
      passwordHash,
      role: 'citizen',
      agencyId: null,
      managedWard: null,
      homeWard: dto.homeWard ?? null,
      isActive: true,
    });

    const familyId = randomUUID();
    const refresh = this.tokenService.createRefreshToken();
    await this.authRepository.insertRefreshToken({
      userId: createdUser.id,
      tokenHash: refresh.tokenHash,
      familyId,
      deviceInfo: dto.deviceInfo ?? null,
      expiresAt: refresh.expiresAt,
    });

    return this.buildAuthResponse(createdUser, refresh.rawToken, null);
  }

  async login(dto: LoginDto): Promise<AuthTokenResponse> {
    const identifier = dto.identifier.trim();
    const isEmail = isEmailIdentifier(identifier);
    const phone = isEmail ? null : normalizePhone(identifier);
    const email = isEmail ? normalizeEmail(identifier) : null;

    const user = await this.authRepository.findUserByPhoneOrEmail(phone, email);
    if (!user) {
      throw new UnauthorizedException('Invalid credentials');
    }

    const passwordMatches = await bcrypt.compare(
      dto.password,
      user.passwordHash,
    );
    if (!passwordMatches) {
      throw new UnauthorizedException('Invalid credentials');
    }

    if (!user.isActive) {
      throw new ForbiddenException('Account is deactivated');
    }

    const userWithAgency = await this.authRepository.findUserByIdWithAgency(
      user.id,
    );
    const familyId = randomUUID();
    const refresh = this.tokenService.createRefreshToken();
    await this.authRepository.insertRefreshToken({
      userId: user.id,
      tokenHash: refresh.tokenHash,
      familyId,
      deviceInfo: dto.deviceInfo ?? null,
      expiresAt: refresh.expiresAt,
    });

    return this.buildAuthResponse(
      user,
      refresh.rawToken,
      userWithAgency?.agency ?? null,
    );
  }

  async refresh(dto: RefreshTokenDto): Promise<AuthTokenResponse> {
    const tokenHash = hashRefreshToken(dto.refreshToken);
    const storedToken =
      await this.authRepository.findRefreshTokenByHash(tokenHash);

    if (!storedToken) {
      throw new UnauthorizedException('Invalid refresh token');
    }

    if (storedToken.revokedAt !== null) {
      await this.authRepository.revokeTokenFamily(storedToken.familyId);
      throw new UnauthorizedException('Refresh token has been revoked');
    }

    if (storedToken.expiresAt.getTime() <= Date.now()) {
      await this.authRepository.revokeRefreshTokenByHashForUser(
        tokenHash,
        storedToken.userId,
      );
      throw new UnauthorizedException('Refresh token has expired');
    }

    const record = await this.authRepository.findUserByIdWithAgency(
      storedToken.userId,
    );
    if (!record) {
      throw new UnauthorizedException('User account no longer exists');
    }

    if (!record.user.isActive) {
      await this.authRepository.revokeAllActiveTokensForUser(record.user.id);
      throw new ForbiddenException('Account is deactivated');
    }

    const nextRefresh = this.tokenService.createRefreshToken();
    const rotated = await this.authRepository.rotateRefreshToken(
      storedToken.id,
      {
        userId: record.user.id,
        tokenHash: nextRefresh.tokenHash,
        familyId: storedToken.familyId,
        deviceInfo: dto.deviceInfo ?? storedToken.deviceInfo ?? null,
        expiresAt: nextRefresh.expiresAt,
      },
    );
    if (!rotated) {
      throw new UnauthorizedException('Refresh token has been revoked');
    }

    return this.buildAuthResponse(
      record.user,
      nextRefresh.rawToken,
      record.agency,
    );
  }

  async logout(userId: number, dto: LogoutDto): Promise<{ loggedOut: true }> {
    const tokenHash = hashRefreshToken(dto.refreshToken);
    await this.authRepository.revokeRefreshTokenByHashForUser(
      tokenHash,
      userId,
    );
    return { loggedOut: true };
  }

  async logoutAll(userId: number): Promise<{ revokedCount: number }> {
    const revokedCount =
      await this.authRepository.revokeAllActiveTokensForUser(userId);
    return { revokedCount };
  }

  async changePassword(
    userId: number,
    dto: ChangePasswordDto,
  ): Promise<{ changed: true }> {
    if (dto.currentPassword === dto.newPassword) {
      throw new BadRequestException(
        'New password must be different from current password',
      );
    }

    const record = await this.authRepository.findUserByIdWithAgency(userId);
    if (!record) {
      throw new NotFoundException('User not found');
    }
    if (!record.user.isActive) {
      throw new ForbiddenException('Account is deactivated');
    }

    const matches = await bcrypt.compare(
      dto.currentPassword,
      record.user.passwordHash,
    );
    if (!matches) {
      throw new BadRequestException('Current password is incorrect');
    }

    const newHash = await bcrypt.hash(dto.newPassword, BCRYPT_ROUNDS);
    await this.authRepository.updatePasswordAndRevokeTokens(userId, newHash);
    return { changed: true };
  }

  async getMe(userId: number): Promise<UserPublicProfile> {
    const record = await this.authRepository.findUserByIdWithAgency(userId);
    if (!record) {
      throw new NotFoundException('User not found');
    }
    if (!record.user.isActive) {
      throw new ForbiddenException('Account is deactivated');
    }
    return toUserPublicProfile(record.user, record.agency);
  }

  private async buildAuthResponse(
    user: UserRow,
    refreshToken: string,
    agency: AgencySummary | null,
  ): Promise<AuthTokenResponse> {
    const { accessToken, expiresIn } = await this.tokenService.signAccessToken({
      id: user.id,
      role: user.role,
      agencyId: user.agencyId,
      managedWard: user.managedWard,
    });

    return {
      accessToken,
      refreshToken,
      expiresIn,
      user: toUserPublicProfile(user, agency),
    };
  }
}
