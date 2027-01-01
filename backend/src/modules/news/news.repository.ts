import { Injectable } from '@nestjs/common';
import { desc, eq } from 'drizzle-orm';
import { DatabaseService } from '../../database/database.service.js';
import { news, users, type NewsRow } from '../../database/schema/index.js';

export interface NewsWithAuthor {
  id: number;
  title: string;
  content: string;
  imageUrl: string;
  authorId: number | null;
  authorName: string | null;
  createdAt: Date;
  updatedAt: Date;
}

export interface CreateNewsData {
  title: string;
  content: string;
  imageUrl: string;
  authorId: number;
}

export interface UpdateNewsData {
  title?: string;
  content?: string;
  imageUrl?: string;
}

@Injectable()
export class NewsRepository {
  constructor(private readonly databaseService: DatabaseService) {}

  findAll(): Promise<NewsWithAuthor[]> {
    return this.databaseService.db
      .select({
        id: news.id,
        title: news.title,
        content: news.content,
        imageUrl: news.imageUrl,
        authorId: news.authorId,
        authorName: users.fullName,
        createdAt: news.createdAt,
        updatedAt: news.updatedAt,
      })
      .from(news)
      .leftJoin(users, eq(news.authorId, users.id))
      .orderBy(desc(news.createdAt), desc(news.id));
  }

  async findById(id: number): Promise<NewsWithAuthor | null> {
    const [row] = await this.databaseService.db
      .select({
        id: news.id,
        title: news.title,
        content: news.content,
        imageUrl: news.imageUrl,
        authorId: news.authorId,
        authorName: users.fullName,
        createdAt: news.createdAt,
        updatedAt: news.updatedAt,
      })
      .from(news)
      .leftJoin(users, eq(news.authorId, users.id))
      .where(eq(news.id, id))
      .limit(1);

    return row ?? null;
  }

  async create(data: CreateNewsData): Promise<NewsRow> {
    const [created] = await this.databaseService.db
      .insert(news)
      .values({
        title: data.title,
        content: data.content,
        imageUrl: data.imageUrl,
        authorId: data.authorId,
      })
      .returning();

    return created;
  }

  async update(id: number, data: UpdateNewsData): Promise<NewsRow | null> {
    const [updated] = await this.databaseService.db
      .update(news)
      .set({
        ...data,
        updatedAt: new Date(),
      })
      .where(eq(news.id, id))
      .returning();

    return updated ?? null;
  }

  async remove(id: number): Promise<boolean> {
    const deleted = await this.databaseService.db
      .delete(news)
      .where(eq(news.id, id))
      .returning({ id: news.id });

    return deleted.length > 0;
  }
}
