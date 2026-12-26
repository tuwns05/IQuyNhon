import { Injectable, NotFoundException } from '@nestjs/common';
import { ReportEntity, ReportStatus } from './entities/report.entity.js';
import { ReportStatusPolicy } from './report-status.policy.js';
import { ReportsRepository } from './reports.repository.js';

@Injectable()
export class ReportsService {
  constructor(
    private readonly reportsRepository: ReportsRepository,
    private readonly reportStatusPolicy: ReportStatusPolicy,
  ) {}

  findAll(): Promise<ReportEntity[]> {
    return this.reportsRepository.findAll();
  }

  async findById(id: string): Promise<ReportEntity> {
    const report = await this.reportsRepository.findById(id);
    if (!report) {
      throw new NotFoundException(`Report ${id} not found`);
    }
    return report;
  }

  canChangeStatus(from: ReportStatus, to: ReportStatus): boolean {
    return this.reportStatusPolicy.canTransition(from, to);
  }

  // TODO: Implement create report flow (validate DTO, resolve ward via GeoModule, persist).
  // TODO: Implement update status flow using reportStatusPolicy.assertTransition().
  // TODO: Emit domain events from ./events/ for notifications, feed, and scheduled jobs.
}
