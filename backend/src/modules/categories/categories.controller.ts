import {
  Body,
  Controller,
  Get,
  Param,
  ParseIntPipe,
  Patch,
  Post,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Public } from '../../common/decorators/public.decorator.js';
import { Roles } from '../../common/decorators/roles.decorator.js';
import type { CategoryWithAgency } from './categories.repository.js';
import { CategoriesService } from './categories.service.js';
import { CreateCategoryDto } from './dto/create-category.dto.js';
import { UpdateCategoryDto } from './dto/update-category.dto.js';

@ApiTags('Categories')
@Controller('categories')
export class CategoriesController {
  constructor(private readonly categoriesService: CategoriesService) {}

  @Public()
  @Get()
  @ApiOperation({ summary: 'List all categories with default agency' })
  findAll(): Promise<CategoryWithAgency[]> {
    return this.categoriesService.findAll();
  }

  @ApiBearerAuth()
  @Roles('dispatcher')
  @Post()
  @ApiOperation({ summary: 'Create a new report category (FR-DP08)' })
  create(@Body() dto: CreateCategoryDto): Promise<CategoryWithAgency> {
    return this.categoriesService.create(dto);
  }

  @ApiBearerAuth()
  @Roles('dispatcher')
  @Patch(':id')
  @ApiOperation({ summary: 'Update a report category (FR-DP08)' })
  update(
    @Param('id', ParseIntPipe) id: number,
    @Body() dto: UpdateCategoryDto,
  ): Promise<CategoryWithAgency> {
    return this.categoriesService.update(id, dto);
  }
}
