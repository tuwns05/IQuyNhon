import { Injectable, NotFoundException } from '@nestjs/common';
import type { AgencyRow } from '../../database/schema/index.js';
import {
  AgenciesRepository,
  type UpdateAgencyData,
} from './agencies.repository.js';
import type { ListAgenciesQueryDto } from './dto/list-agencies-query.dto.js';
import type { UpdateAgencyDto } from './dto/update-agency.dto.js';

@Injectable()
export class AgenciesService {
  constructor(private readonly agenciesRepository: AgenciesRepository) {}

  listActive(): Promise<AgencyRow[]> {
    return this.agenciesRepository.findActive();
  }

  listManage(query: ListAgenciesQueryDto): Promise<AgencyRow[]> {
    return this.agenciesRepository.findAll(query.isActive);
  }

  async findById(id: number): Promise<AgencyRow> {
    const agency = await this.agenciesRepository.findById(id);
    if (!agency) {
      throw new NotFoundException(`Agency ${id} not found`);
    }
    return agency;
  }

  async update(id: number, dto: UpdateAgencyDto): Promise<AgencyRow> {
    const data: UpdateAgencyData = {};
    if (dto.name !== undefined) {
      data.name = dto.name.trim();
    }
    if (dto.hotline !== undefined) {
      data.hotline = dto.hotline === null ? null : dto.hotline.trim();
    }
    if (dto.isActive !== undefined) {
      data.isActive = dto.isActive;
    }

    const updated =
      Object.keys(data).length === 0
        ? await this.agenciesRepository.findById(id)
        : await this.agenciesRepository.update(id, data);

    if (!updated) {
      throw new NotFoundException(`Agency ${id} not found`);
    }

    return updated;
  }
}
