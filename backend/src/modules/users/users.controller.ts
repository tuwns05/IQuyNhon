import {
  Body,
  Controller,
  Get,
  Param,
  ParseIntPipe,
  Patch,
  Post,
  Query,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { CurrentUser } from '../../common/decorators/current-user.decorator.js';
import { Roles } from '../../common/decorators/roles.decorator.js';
import type { AuthUser } from '../../common/types/auth-user.interface.js';
import type { UserPublicProfile } from '../auth/utils/user-serializer.util.js';
import { CreateUserDto } from './dto/create-user.dto.js';
import { ListUsersQueryDto } from './dto/list-users-query.dto.js';
import { UpdateMyProfileDto } from './dto/update-my-profile.dto.js';
import { UpdateUserDto } from './dto/update-user.dto.js';
import {
  UsersService,
  type PaginatedUsersResponse,
} from './users.service.js';

@ApiTags('Users')
@ApiBearerAuth()
@Controller('users')
export class UsersController {
  constructor(private readonly usersService: UsersService) {}

  @Patch('me')
  @ApiOperation({ summary: 'Update own profile, homeWard, or fcmToken' })
  updateMyProfile(
    @CurrentUser() user: AuthUser,
    @Body() dto: UpdateMyProfileDto,
  ): Promise<UserPublicProfile> {
    return this.usersService.updateMyProfile(user.id, dto);
  }

  @Roles('dispatcher')
  @Get()
  @ApiOperation({ summary: 'List users with pagination and filters (FR-DP08)' })
  list(@Query() query: ListUsersQueryDto): Promise<PaginatedUsersResponse> {
    return this.usersService.list(query);
  }

  @Roles('dispatcher')
  @Get(':id')
  @ApiOperation({ summary: 'Get user detail by id (FR-DP08)' })
  findById(@Param('id', ParseIntPipe) id: number): Promise<UserPublicProfile> {
    return this.usersService.findById(id);
  }

  @Roles('dispatcher')
  @Post()
  @ApiOperation({ summary: 'Create agency or dispatcher account (FR-DP08)' })
  create(@Body() dto: CreateUserDto): Promise<UserPublicProfile> {
    return this.usersService.create(dto);
  }

  @Roles('dispatcher')
  @Patch(':id')
  @ApiOperation({
    summary: 'Update user role, agency, ward, or active status (FR-DP08)',
  })
  updateByAdmin(
    @Param('id', ParseIntPipe) id: number,
    @Body() dto: UpdateUserDto,
    @CurrentUser() currentUser: AuthUser,
  ): Promise<UserPublicProfile> {
    return this.usersService.updateByAdmin(id, dto, currentUser.id);
  }
}
