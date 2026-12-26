import { BadRequestException, Injectable } from '@nestjs/common';
import { ReportStatus } from './entities/report.entity.js';

@Injectable()
export class ReportStatusPolicy {
  private readonly transitions: Record<ReportStatus, readonly ReportStatus[]> = {
    [ReportStatus.PENDING]: [ReportStatus.IN_PROGRESS, ReportStatus.REJECTED],
    [ReportStatus.IN_PROGRESS]: [ReportStatus.RESOLVED, ReportStatus.REJECTED],
    [ReportStatus.RESOLVED]: [ReportStatus.CLOSED, ReportStatus.IN_PROGRESS],
    [ReportStatus.CLOSED]: [],
    [ReportStatus.REJECTED]: [],
  };

  canTransition(from: ReportStatus, to: ReportStatus): boolean {
    return this.transitions[from].includes(to);
  }

  assertTransition(from: ReportStatus, to: ReportStatus): void {
    if (!this.canTransition(from, to)) {
      throw new BadRequestException(
        `Invalid report status transition: ${from} -> ${to}`,
      );
    }
  }
}
