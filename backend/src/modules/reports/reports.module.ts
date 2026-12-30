import { Module } from '@nestjs/common';
import { AgenciesModule } from '../agencies/agencies.module.js';
import { ReportStatusPolicy } from './report-status.policy.js';
import { ReportsController } from './reports.controller.js';
import { ReportsRepository } from './reports.repository.js';
import { ReportsService } from './reports.service.js';

@Module({
  imports: [AgenciesModule],
  controllers: [ReportsController],
  providers: [ReportsService, ReportsRepository, ReportStatusPolicy],
  exports: [ReportsService, ReportsRepository, ReportStatusPolicy],
})
export class ReportsModule {}
