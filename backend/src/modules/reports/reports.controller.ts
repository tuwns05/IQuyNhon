import {
  Body,
  Controller,
  Get,
  Param,
  ParseIntPipe,
  Patch,
  Query,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { CurrentUser } from '../../common/decorators/current-user.decorator.js';
import { Roles } from '../../common/decorators/roles.decorator.js';
import type { AuthUser } from '../../common/types/auth-user.interface.js';
import { ApproveReportDto } from './dto/approve-report.dto.js';
import { ListReportsQueryDto } from './dto/list-reports-query.dto.js';
import { RejectReportDto } from './dto/reject-report.dto.js';
import { VerifyReportDto } from './dto/verify-report.dto.js';
import type {
  DispatcherDashboardResponse,
  DispatcherReportDetail,
  PaginatedReportsResponse,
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

  @Roles('dispatcher')
  @Get()
  @ApiOperation({
    summary: 'List reports with filters and duplicate-location detection',
  })
  list(@Query() query: ListReportsQueryDto): Promise<PaginatedReportsResponse> {
    return this.reportsService.list(query);
  }

  @Roles('dispatcher')
  @Get(':id')
  @ApiOperation({ summary: 'Get report detail, duplicates, and timeline logs' })
  findById(
    @Param('id', ParseIntPipe) id: number,
  ): Promise<DispatcherReportDetail> {
    return this.reportsService.findById(id);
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
