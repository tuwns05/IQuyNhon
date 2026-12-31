import { Module } from '@nestjs/common';
import { ReportsModule } from '../reports/reports.module.js';
import { AgencyTasksController } from './agency-tasks.controller.js';
import { AgencyTasksRepository } from './agency-tasks.repository.js';
import { AgencyTasksService } from './agency-tasks.service.js';

@Module({
  imports: [ReportsModule],
  controllers: [AgencyTasksController],
  providers: [AgencyTasksService, AgencyTasksRepository],
  exports: [AgencyTasksService, AgencyTasksRepository],
})
export class AgencyTasksModule {}
