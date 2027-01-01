import { Injectable, NotFoundException } from '@nestjs/common';
import type { CreateNewsDto } from './dto/create-news.dto.js';
import type { UpdateNewsDto } from './dto/update-news.dto.js';
import { NewsRepository, type NewsWithAuthor } from './news.repository.js';

@Injectable()
export class NewsService {
  constructor(private readonly newsRepository: NewsRepository) {}

  findAll(): Promise<NewsWithAuthor[]> {
    return this.newsRepository.findAll();
  }

  async findById(id: number): Promise<NewsWithAuthor> {
    const item = await this.newsRepository.findById(id);
    if (!item) {
      throw new NotFoundException(`Không tìm thấy tin tức #${id}`);
    }
    return item;
  }

  async create(dto: CreateNewsDto, authorId: number): Promise<NewsWithAuthor> {
    const created = await this.newsRepository.create({
      title: dto.title.trim(),
      content: dto.content.trim(),
      imageUrl: dto.imageUrl.trim(),
      authorId,
    });
    return this.findById(created.id);
  }

  async update(id: number, dto: UpdateNewsDto): Promise<NewsWithAuthor> {
    const existing = await this.newsRepository.findById(id);
    if (!existing) {
      throw new NotFoundException(`Không tìm thấy tin tức #${id}`);
    }
    await this.newsRepository.update(id, {
      ...(dto.title !== undefined ? { title: dto.title.trim() } : {}),
      ...(dto.content !== undefined ? { content: dto.content.trim() } : {}),
      ...(dto.imageUrl !== undefined ? { imageUrl: dto.imageUrl.trim() } : {}),
    });
    return this.findById(id);
  }

  async remove(id: number): Promise<{ deleted: true; id: number }> {
    const deleted = await this.newsRepository.remove(id);
    if (!deleted) {
      throw new NotFoundException(`Không tìm thấy tin tức #${id}`);
    }
    return { deleted: true, id };
  }
}
