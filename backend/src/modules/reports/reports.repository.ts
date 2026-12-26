import { Injectable } from '@nestjs/common';
import { ReportEntity } from './entities/report.entity.js';

// TODO: Replace stub methods with actual database/ORM persistence.
@Injectable()
export class ReportsRepository {
  findAll(): Promise<ReportEntity[]> {
    return Promise.resolve([]);
  }

  findById(_id: string): Promise<ReportEntity | null> {
    return Promise.resolve(null);
  }
}
