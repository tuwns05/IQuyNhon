import { NotFoundException } from '@nestjs/common';
import type { NewsRepository, NewsWithAuthor } from './news.repository.js';
import { NewsService } from './news.service.js';

function createNews(overrides: Partial<NewsWithAuthor> = {}): NewsWithAuthor {
  return {
    id: 1,
    title: 'Khai mạc lễ hội du lịch biển Quy Nhơn',
    content: 'Nội dung chi tiết sự kiện du lịch biển mùa xuân tại Quy Nhơn.',
    imageUrl: 'https://example.com/news.jpg',
    authorId: 1,
    authorName: 'Điều phối viên Quy Nhơn',
    createdAt: new Date('2027-01-01T00:00:00.000Z'),
    updatedAt: new Date('2027-01-01T00:00:00.000Z'),
    ...overrides,
  };
}

describe('NewsService', () => {
  const repositoryMock = {
    findAll: vi.fn(),
    findById: vi.fn(),
    create: vi.fn(),
    update: vi.fn(),
    remove: vi.fn(),
  };

  const service = new NewsService(repositoryMock as unknown as NewsRepository);

  beforeEach(() => {
    vi.clearAllMocks();
  });

  it('lists all public news articles', async () => {
    repositoryMock.findAll.mockResolvedValue([createNews()]);
    const items = await service.findAll();
    expect(items).toHaveLength(1);
    expect(repositoryMock.findAll).toHaveBeenCalledTimes(1);
  });

  it('throws NotFoundException when article does not exist', async () => {
    repositoryMock.findById.mockResolvedValue(null);
    await expect(service.findById(999)).rejects.toThrow(NotFoundException);
  });

  it('creates a trimmed news article and returns populated detail', async () => {
    repositoryMock.create.mockResolvedValue({ id: 5 });
    repositoryMock.findById.mockResolvedValue(createNews({ id: 5 }));

    const created = await service.create(
      {
        title: '  Tiêu đề mới  ',
        content: '  Nội dung bài viết dài hơn 10 ký tự  ',
        imageUrl: '  https://example.com/a.jpg  ',
      },
      7,
    );

    expect(created.id).toBe(5);
    expect(repositoryMock.create).toHaveBeenCalledWith({
      title: 'Tiêu đề mới',
      content: 'Nội dung bài viết dài hơn 10 ký tự',
      imageUrl: 'https://example.com/a.jpg',
      authorId: 7,
    });
  });

  it('updates an existing news article', async () => {
    repositoryMock.findById
      .mockResolvedValueOnce(createNews({ id: 1 }))
      .mockResolvedValueOnce(createNews({ id: 1, title: 'Đã cập nhật' }));
    repositoryMock.update.mockResolvedValue({ id: 1 });

    const updated = await service.update(1, { title: '  Đã cập nhật ' });
    expect(updated.title).toBe('Đã cập nhật');
    expect(repositoryMock.update).toHaveBeenCalledWith(1, {
      title: 'Đã cập nhật',
    });
  });

  it('deletes an existing news article and throws when missing', async () => {
    repositoryMock.remove.mockResolvedValueOnce(true);
    await expect(service.remove(1)).resolves.toEqual({ deleted: true, id: 1 });

    repositoryMock.remove.mockResolvedValueOnce(false);
    await expect(service.remove(999)).rejects.toThrow(NotFoundException);
  });
});
