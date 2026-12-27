import { Controller, Get } from '@nestjs/common';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import { Public } from './common/decorators/public.decorator.js';
import {
  AppService,
  type HealthCheckResult,
  type ServiceInfo,
} from './app.service.js';

@ApiTags('Health')
@Public()
@Controller()
export class AppController {
  constructor(private readonly appService: AppService) {}

  @Get()
  @ApiOperation({ summary: 'Service metadata' })
  getInfo(): ServiceInfo {
    return this.appService.getInfo();
  }

  @Get('health')
  @ApiOperation({ summary: 'Service and database health check' })
  getHealth(): Promise<HealthCheckResult> {
    return this.appService.getHealth();
  }
}
