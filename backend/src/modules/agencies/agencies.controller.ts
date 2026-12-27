import {
  Body,
  Controller,
  Get,
  Param,
  ParseIntPipe,
  Patch,
  Query,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Public } from '../../common/decorators/public.decorator.js';
import { Roles } from '../../common/decorators/roles.decorator.js';
import type { AgencyRow } from '../../database/schema/index.js';
import { AgenciesService } from './agencies.service.js';
import { ListAgenciesQueryDto } from './dto/list-agencies-query.dto.js';
import { UpdateAgencyDto } from './dto/update-agency.dto.js';

@ApiTags('Agencies')
@Controller('agencies')
export class AgenciesController {
  constructor(private readonly agenciesService: AgenciesService) {}

  @Public()
  @Get()
  @ApiOperation({ summary: 'List active agencies' })
  listActive(): Promise<AgencyRow[]> {
    return this.agenciesService.listActive();
  }

  @ApiBearerAuth()
  @Roles('dispatcher')
  @Get('manage')
  @ApiOperation({ summary: 'List all agencies for management (FR-DP08)' })
  listManage(@Query() query: ListAgenciesQueryDto): Promise<AgencyRow[]> {
    return this.agenciesService.listManage(query);
  }

  @Public()
  @Get(':id')
  @ApiOperation({ summary: 'Get agency detail by id' })
  findById(@Param('id', ParseIntPipe) id: number): Promise<AgencyRow> {
    return this.agenciesService.findById(id);
  }

  @ApiBearerAuth()
  @Roles('dispatcher')
  @Patch(':id')
  @ApiOperation({ summary: 'Update agency metadata or active status' })
  update(
    @Param('id', ParseIntPipe) id: number,
    @Body() dto: UpdateAgencyDto,
  ): Promise<AgencyRow> {
    return this.agenciesService.update(id, dto);
  }
}
