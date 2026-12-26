import { Controller, Get, Param } from '@nestjs/common';
import { ReportEntity } from './entities/report.entity.js';
import { ReportsService } from './reports.service.js';

@Controller('reports')
export class ReportsController {
  constructor(private readonly reportsService: ReportsService) {}

  @Get()
  findAll(): Promise<ReportEntity[]> {
    return this.reportsService.findAll();
  }

  @Get(':id')
  findById(@Param('id') id: string): Promise<ReportEntity> {
    return this.reportsService.findById(id);
  }

  // TODO: Add @Post() endpoint with CreateReportDto from ./dto/.
  // TODO: Add @Patch(':id/status') endpoint with UpdateReportStatusDto.
  // TODO: Apply auth/role guards and decorators from src/common/.
}
