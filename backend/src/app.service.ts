import { Injectable } from '@nestjs/common';
import {
  DatabaseService,
  type DatabaseHealthStatus,
} from './database/database.service.js';

export interface ServiceInfo {
  status: 'ok';
  service: 'iquynhon-backend';
}

export interface HealthCheckResult {
  status: 'ok';
  database: DatabaseHealthStatus;
}

@Injectable()
export class AppService {
  constructor(private readonly databaseService: DatabaseService) {}

  getInfo(): ServiceInfo {
    return {
      status: 'ok',
      service: 'iquynhon-backend',
    };
  }

  async getHealth(): Promise<HealthCheckResult> {
    const database = await this.databaseService.ping();
    return {
      status: 'ok',
      database,
    };
  }
}
