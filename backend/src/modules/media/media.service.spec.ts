import { BadRequestException } from '@nestjs/common';
import sharp from 'sharp';
import { describe, expect, it, vi } from 'vitest';
import type { AppConfig } from '../../config/app.config.js';
import { MAX_IMAGE_SIZE_BYTES, MediaService } from './media.service.js';
import type { MinioStorageService } from './minio-storage.service.js';
import type { VideoProcessorService } from './video-processor.service.js';

function createMediaService(
  overrides: {
    maxVideoSeconds?: number;
    uploadObject?: ReturnType<typeof vi.fn>;
    probeDurationSeconds?: ReturnType<typeof vi.fn>;
    extractThumbnailBuffer?: ReturnType<typeof vi.fn>;
  } = {},
) {
  const config = {
    mediaMaxVideoSeconds: overrides.maxVideoSeconds ?? 15,
  } as AppConfig;

  const uploadObject =
    overrides.uploadObject ??
    vi.fn(async (key: string) => `http://localhost:9000/iquynhon-media/${key}`);
  const storage = { uploadObject } as unknown as MinioStorageService;

  const videoProcessor = {
    probeDurationSeconds:
      overrides.probeDurationSeconds ?? vi.fn().mockResolvedValue(10),
    extractThumbnailBuffer:
      overrides.extractThumbnailBuffer ??
      vi.fn().mockResolvedValue(Buffer.from('RIFF1234WEBP')),
  } as unknown as VideoProcessorService;

  return {
    service: new MediaService(config, storage, videoProcessor),
    uploadObject,
    videoProcessor,
  };
}

describe('MediaService', () => {
  it('uploads valid PNG image and generates a WebP thumbnail', async () => {
    const pngBuffer = await sharp({
      create: {
        width: 400,
        height: 300,
        channels: 3,
        background: { r: 20, g: 120, b: 90 },
      },
    })
      .png()
      .toBuffer();

    const { service, uploadObject } = createMediaService();
    const result = await service.uploadFile({
      mimetype: 'image/png',
      size: pngBuffer.length,
      buffer: pngBuffer,
    });

    expect(result.mediaType).toBe('image');
    expect(result.url).toMatch(/\/uploads\/images\/.+\.png$/);
    expect(result.thumbnailUrl).toMatch(/\/uploads\/thumbs\/.+\.webp$/);
    expect(uploadObject).toHaveBeenCalledTimes(2);
  });

  it('rejects unsupported MIME types and mismatched magic bytes', async () => {
    const { service } = createMediaService();

    await expect(
      service.uploadFile({
        mimetype: 'application/pdf',
        size: 100,
        buffer: Buffer.from('%PDF-1.4 fake pdf'),
      }),
    ).rejects.toThrow(BadRequestException);

    await expect(
      service.uploadFile({
        mimetype: 'image/png',
        size: 32,
        buffer: Buffer.from('not-a-real-png-buffer-content'),
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('rejects images exceeding 10MB', async () => {
    const { service } = createMediaService();
    const fakeJpegHeader = Buffer.alloc(32);
    fakeJpegHeader[0] = 0xff;
    fakeJpegHeader[1] = 0xd8;
    fakeJpegHeader[2] = 0xff;

    await expect(
      service.uploadFile({
        mimetype: 'image/jpeg',
        size: MAX_IMAGE_SIZE_BYTES + 1,
        buffer: fakeJpegHeader,
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('rejects videos exceeding maxVideoSeconds (15s)', async () => {
    const fakeMp4 = Buffer.from([
      0x00, 0x00, 0x00, 0x18, 0x66, 0x74, 0x79, 0x70, 0x6d, 0x70, 0x34, 0x32,
    ]);
    const { service } = createMediaService({
      maxVideoSeconds: 15,
      probeDurationSeconds: vi.fn().mockResolvedValue(22.5),
    });

    await expect(
      service.uploadFile({
        mimetype: 'video/mp4',
        size: fakeMp4.length,
        buffer: fakeMp4,
      }),
    ).rejects.toThrow(/15 giây/);
  });

  it('uploads short video within limit and generates thumbnail', async () => {
    const fakeMp4 = Buffer.from([
      0x00, 0x00, 0x00, 0x18, 0x66, 0x74, 0x79, 0x70, 0x6d, 0x70, 0x34, 0x32,
    ]);
    const { service, uploadObject } = createMediaService({
      maxVideoSeconds: 15,
      probeDurationSeconds: vi.fn().mockResolvedValue(12.4),
    });

    const result = await service.uploadFile({
      mimetype: 'video/mp4',
      size: fakeMp4.length,
      buffer: fakeMp4,
    });

    expect(result.mediaType).toBe('video');
    expect(result.durationSec).toBe(12.4);
    expect(result.url).toMatch(/\/uploads\/videos\/.+\.mp4$/);
    expect(result.thumbnailUrl).toMatch(/\/uploads\/thumbs\/.+\.webp$/);
    expect(uploadObject).toHaveBeenCalledTimes(2);
  });
});
