import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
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
import { ApproveReportDto } from './dto/approve-report.dto.js';
import { CancelReportDto } from './dto/cancel-report.dto.js';
import { CreateReportDto } from './dto/create-report.dto.js';
import { ListReportsQueryDto } from './dto/list-reports-query.dto.js';
import { MyReportsQueryDto } from './dto/my-reports-query.dto.js';
import { RateReportDto } from './dto/rate-report.dto.js';
import { RejectReportDto } from './dto/reject-report.dto.js';
import { ReopenReportDto } from './dto/reopen-report.dto.js';
import { UpdateReportDto } from './dto/update-report.dto.js';
import { VerifyReportDto } from './dto/verify-report.dto.js';
import type {
  DispatcherDashboardResponse,
  DispatcherReportDetail,
  PaginatedMyReportsResponse,
  PaginatedReportsResponse,
  UpvoteResponse,
} from './entities/report.entity.js';
import { ReportsService } from './reports.service.js';

@ApiTags('Reports')
@ApiBearerAuth()
@Controller('reports')
export class ReportsController {
  constructor(private readonly reportsService: ReportsService) {}

  @Roles('dispatcher')
  @Get('dashboard')
  @ApiOperation({
    summary: 'Get dispatcher KPI overview and 6-agency performance stats',
  })
  getDashboard(): Promise<DispatcherDashboardResponse> {
    return this.reportsService.getDashboard();
  }

  @Roles('citizen')
  @Get('my')
  @ApiOperation({
    summary: 'List current citizen reports with optional status filter',
  })
  listMyReports(
    @Query() query: MyReportsQueryDto,
    @CurrentUser() user: AuthUser,
  ): Promise<PaginatedMyReportsResponse> {
    return this.reportsService.listMyReports(query, user);
  }

  @Roles('dispatcher')
  @Get()
  @ApiOperation({
    summary: 'List reports with filters and duplicate-location detection',
  })
  list(@Query() query: ListReportsQueryDto): Promise<PaginatedReportsResponse> {
    return this.reportsService.list(query);
  }

  @Roles('citizen')
  @Post()
  @ApiOperation({ summary: 'Create a new citizen report' })
  create(
    @Body() dto: CreateReportDto,
    @CurrentUser() user: AuthUser,
  ): Promise<DispatcherReportDetail> {
    return this.reportsService.create(dto, user);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get report detail, duplicates, and timeline logs' })
  findById(
    @Param('id', ParseIntPipe) id: number,
    @CurrentUser() user: AuthUser,
  ): Promise<DispatcherReportDetail> {
    return this.reportsService.findById(id, user);
  }

  @Roles('citizen')
  @Patch(':id')
  @ApiOperation({ summary: 'Update a pending report owned by citizen' })
  update(
    @Param('id', ParseIntPipe) id: number,
    @Body() dto: UpdateReportDto,
    @CurrentUser() user: AuthUser,
  ): Promise<DispatcherReportDetail> {
    return this.reportsService.update(id, dto, user);
  }

  @Roles('citizen')
  @Post(':id/cancel')
  @HttpCode(200)
  @ApiOperation({
    summary: 'Cancel own pending or unacknowledged urgent report',
  })
  cancel(
    @Param('id', ParseIntPipe) id: number,
    @Body() dto: CancelReportDto,
    @CurrentUser() user: AuthUser,
  ): Promise<DispatcherReportDetail> {
    return this.reportsService.cancel(id, dto, user);
  }

  @Post(':id/upvote')
  @HttpCode(200)
  @ApiOperation({ summary: 'Upvote a public report (idempotent)' })
  upvote(
    @Param('id', ParseIntPipe) id: number,
    @CurrentUser() user: AuthUser,
  ): Promise<UpvoteResponse> {
    return this.reportsService.upvote(id, user);
  }

  @Delete(':id/upvote')
  @HttpCode(200)
  @ApiOperation({ summary: 'Remove upvote from a public report (idempotent)' })
  removeUpvote(
    @Param('id', ParseIntPipe) id: number,
    @CurrentUser() user: AuthUser,
  ): Promise<UpvoteResponse> {
    return this.reportsService.removeUpvote(id, user);
  }

  @Roles('citizen')
  @Post(':id/rate')
  @HttpCode(200)
  @ApiOperation({
    summary: 'Rate a resolved report (3-5 closes, 1-2 reopens)',
  })
  rate(
    @Param('id', ParseIntPipe) id: number,
    @Body() dto: RateReportDto,
    @CurrentUser() user: AuthUser,
  ): Promise<DispatcherReportDetail> {
    return this.reportsService.rate(id, dto, user);
  }

  @Roles('citizen')
  @Post(':id/reopen')
  @HttpCode(200)
  @ApiOperation({ summary: 'Reopen a resolved report owned by citizen' })
  reopen(
    @Param('id', ParseIntPipe) id: number,
    @Body() dto: ReopenReportDto,
    @CurrentUser() user: AuthUser,
  ): Promise<DispatcherReportDetail> {
    return this.reportsService.reopen(id, dto, user);
  }

  @Roles('dispatcher')
  @Patch(':id/approve')
  @ApiOperation({
    summary: 'Approve a report, assign agency, priority, and due date',
  })
  approve(
    @Param('id', ParseIntPipe) id: number,
    @Body() dto: ApproveReportDto,
    @CurrentUser() user: AuthUser,
  ): Promise<DispatcherReportDetail> {
    return this.reportsService.approve(id, dto, user.id);
  }

  @Roles('dispatcher')
  @Patch(':id/reject')
  @ApiOperation({ summary: 'Reject an invalid report with reason code' })
  reject(
    @Param('id', ParseIntPipe) id: number,
    @Body() dto: RejectReportDto,
    @CurrentUser() user: AuthUser,
  ): Promise<DispatcherReportDetail> {
    return this.reportsService.reject(id, dto, user.id);
  }

  @Roles('dispatcher')
  @Patch(':id/verify')
  @ApiOperation({
    summary: 'Verify officer submission (approve resolved or request rework)',
  })
  verify(
    @Param('id', ParseIntPipe) id: number,
    @Body() dto: VerifyReportDto,
    @CurrentUser() user: AuthUser,
  ): Promise<DispatcherReportDetail> {
    return this.reportsService.verify(id, dto, user.id);
  }
}
