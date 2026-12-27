import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { AgenciesRepository } from '../agencies/agencies.repository.js';
import {
  CategoriesRepository,
  type CategoryWithAgency,
  type UpdateCategoryData,
} from './categories.repository.js';
import type { CreateCategoryDto } from './dto/create-category.dto.js';
import type { UpdateCategoryDto } from './dto/update-category.dto.js';

@Injectable()
export class CategoriesService {
  constructor(
    private readonly categoriesRepository: CategoriesRepository,
    private readonly agenciesRepository: AgenciesRepository,
  ) {}

  findAll(): Promise<CategoryWithAgency[]> {
    return this.categoriesRepository.findAllWithAgency();
  }

  async create(dto: CreateCategoryDto): Promise<CategoryWithAgency> {
    const trimmedName = dto.name.trim();
    const existing = await this.categoriesRepository.findByName(trimmedName);
    if (existing) {
      throw new ConflictException(`Category "${trimmedName}" already exists`);
    }

    const defaultAgencyId = dto.defaultAgencyId ?? null;
    if (defaultAgencyId !== null) {
      const agency = await this.agenciesRepository.findById(defaultAgencyId);
      if (!agency) {
        throw new BadRequestException(`Agency ${defaultAgencyId} not found`);
      }
    }

    const created = await this.categoriesRepository.create({
      name: trimmedName,
      defaultAgencyId,
    });
    const hydrated = await this.categoriesRepository.findByIdWithAgency(
      created.id,
    );
    return hydrated ?? { ...created, defaultAgency: null };
  }

  async update(
    id: number,
    dto: UpdateCategoryDto,
  ): Promise<CategoryWithAgency> {
    const existing = await this.categoriesRepository.findByIdWithAgency(id);
    if (!existing) {
      throw new NotFoundException(`Category ${id} not found`);
    }

    const data: UpdateCategoryData = {};
    if (dto.name !== undefined) {
      const trimmedName = dto.name.trim();
      if (trimmedName !== existing.name) {
        const duplicate =
          await this.categoriesRepository.findByName(trimmedName);
        if (duplicate && duplicate.id !== id) {
          throw new ConflictException(
            `Category "${trimmedName}" already exists`,
          );
        }
      }
      data.name = trimmedName;
    }

    if (dto.defaultAgencyId !== undefined) {
      if (dto.defaultAgencyId !== null) {
        const agency = await this.agenciesRepository.findById(
          dto.defaultAgencyId,
        );
        if (!agency) {
          throw new BadRequestException(
            `Agency ${dto.defaultAgencyId} not found`,
          );
        }
      }
      data.defaultAgencyId = dto.defaultAgencyId;
    }

    if (Object.keys(data).length > 0) {
      await this.categoriesRepository.update(id, data);
    }

    const refreshed = await this.categoriesRepository.findByIdWithAgency(id);
    if (!refreshed) {
      throw new NotFoundException(`Category ${id} not found`);
    }
    return refreshed;
  }
}
