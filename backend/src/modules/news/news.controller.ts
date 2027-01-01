import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseIntPipe,
  Patch,
  Post,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { CurrentUser } from '../../common/decorators/current-user.decorator.js';
import { Public } from '../../common/decorators/public.decorator.js';
import { Roles } from '../../common/decorators/roles.decorator.js';
import type { AuthUser } from '../../common/types/auth-user.interface.js';
import { CreateNewsDto } from './dto/create-news.dto.js';
import { UpdateNewsDto } from './dto/update-news.dto.js';
import type { NewsWithAuthor } from './news.repository.js';
import { NewsService } from './news.service.js';

@ApiTags('News')
@Controller('news')
export class NewsController {
  constructor(private readonly newsService: NewsService) {}

  @Public()
  @Get()
  @ApiOperation({ summary: 'List public general news ordered by newest first' })
  findAll(): Promise<NewsWithAuthor[]> {
    return this.newsService.findAll();
  }

  @Public()
  @Get(':id')
  @ApiOperation({ summary: 'Get news article detail by id' })
  findById(@Param('id', ParseIntPipe) id: number): Promise<NewsWithAuthor> {
    return this.newsService.findById(id);
  }

  @ApiBearerAuth()
  @Roles('dispatcher')
  @Post()
  @ApiOperation({ summary: 'Create a news article (dispatcher only)' })
  create(
    @Body() dto: CreateNewsDto,
    @CurrentUser() user: AuthUser,
  ): Promise<NewsWithAuthor> {
    return this.newsService.create(dto, user.id);
  }

  @ApiBearerAuth()
  @Roles('dispatcher')
  @Patch(':id')
  @ApiOperation({ summary: 'Update a news article (dispatcher only)' })
  update(
    @Param('id', ParseIntPipe) id: number,
    @Body() dto: UpdateNewsDto,
  ): Promise<NewsWithAuthor> {
    return this.newsService.update(id, dto);
  }

  @ApiBearerAuth()
  @Roles('dispatcher')
  @Delete(':id')
  @ApiOperation({ summary: 'Delete a news article (dispatcher only)' })
  remove(
    @Param('id', ParseIntPipe) id: number,
  ): Promise<{ deleted: true; id: number }> {
    return this.newsService.remove(id);
  }
}
