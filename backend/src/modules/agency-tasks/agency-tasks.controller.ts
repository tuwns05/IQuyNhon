import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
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
import {
  AgencyTasksService,
  type AgencyTaskItem,
  type PaginatedAgencyTasksResponse,
  type ReturnTaskResponse,
} from './agency-tasks.service.js';
import { ListAgencyTasksQueryDto } from './dto/list-agency-tasks-query.dto.js';
import { ReturnTaskDto } from './dto/return-task.dto.js';
import { SubmitResolutionDto } from './dto/submit-resolution.dto.js';
import { UpdateTaskProgressDto } from './dto/update-task-progress.dto.js';

@ApiTags('Agency Tasks')
@ApiBearerAuth()
@Roles('agency')
@Controller('agency')
export class AgencyTasksController {
  constructor(private readonly agencyTasksService: AgencyTasksService) {}

  @Get('tasks')
  @ApiOperation({
    summary: 'List tasks assigned to the authenticated field officer agency',
  })
  listTasks(
    @CurrentUser() user: AuthUser,
    @Query() query: ListAgencyTasksQueryDto,
  ): Promise<PaginatedAgencyTasksResponse> {
    return this.agencyTasksService.listTasks(user, query);
  }

  @Post('tasks/:id/acknowledge')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Acknowledge an assigned IN_PROGRESS task as the current officer',
  })
  acknowledge(
    @Param('id', ParseIntPipe) id: number,
    @CurrentUser() user: AuthUser,
  ): Promise<AgencyTaskItem> {
    return this.agencyTasksService.acknowledge(id, user);
  }

  @Patch('tasks/:id/progress')
  @ApiOperation({
    summary: 'Update progress percentage and note for an IN_PROGRESS task',
  })
  updateProgress(
    @Param('id', ParseIntPipe) id: number,
    @Body() dto: UpdateTaskProgressDto,
    @CurrentUser() user: AuthUser,
  ): Promise<AgencyTaskItem> {
    return this.agencyTasksService.updateProgress(id, dto, user);
  }

  @Post('tasks/:id/submit-resolution')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Submit resolution photos and move task to PENDING_VERIFICATION',
  })
  submitResolution(
    @Param('id', ParseIntPipe) id: number,
    @Body() dto: SubmitResolutionDto,
    @CurrentUser() user: AuthUser,
  ): Promise<AgencyTaskItem> {
    return this.agencyTasksService.submitResolution(id, dto, user);
  }

  @Post('tasks/:id/return')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Return an assigned task back to dispatcher PENDING queue',
  })
  returnTask(
    @Param('id', ParseIntPipe) id: number,
    @Body() dto: ReturnTaskDto,
    @CurrentUser() user: AuthUser,
  ): Promise<ReturnTaskResponse> {
    return this.agencyTasksService.returnTask(id, dto, user);
  }
}
