// TODO: Refine status values to match final business workflow.
export enum ReportStatus {
  PENDING = 'PENDING',
  IN_PROGRESS = 'IN_PROGRESS',
  RESOLVED = 'RESOLVED',
  CLOSED = 'CLOSED',
  REJECTED = 'REJECTED',
}

// TODO: Add ORM decorators and domain relations
// (categoryId, reporterId, assigneeId, wardCode, coordinates, media).
export class ReportEntity {
  id: string;
  title: string;
  description: string;
  status: ReportStatus;
  createdAt: Date;
  updatedAt: Date;
}
