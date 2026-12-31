import { BadRequestException, Injectable } from '@nestjs/common';
import type { ReportStatusValue } from '../../database/schema/enums.js';

@Injectable()
export class ReportStatusPolicy {
  private readonly transitions: Record<
    ReportStatusValue,
    readonly ReportStatusValue[]
  > = {
    PENDING: ['IN_PROGRESS', 'REJECTED', 'CANCELLED'],
    IN_PROGRESS: ['PENDING_VERIFICATION', 'PENDING', 'REJECTED', 'CANCELLED'],
    PENDING_VERIFICATION: ['RESOLVED', 'IN_PROGRESS'],
    RESOLVED: ['CLOSED', 'REOPENED'],
    CLOSED: [],
    REOPENED: ['IN_PROGRESS', 'REJECTED'],
    REJECTED: [],
    CANCELLED: [],
  };

  canTransition(from: ReportStatusValue, to: ReportStatusValue): boolean {
    return this.transitions[from].includes(to);
  }

  assertTransition(from: ReportStatusValue, to: ReportStatusValue): void {
    if (!this.canTransition(from, to)) {
      throw new BadRequestException(
        `Không thể chuyển trạng thái phản ánh từ ${from} sang ${to}`,
      );
    }
  }
}
