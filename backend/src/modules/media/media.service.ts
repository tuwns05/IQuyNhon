import { randomUUID } from 'node:crypto';
import { rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { BadRequestException, Inject, Injectable } from '@nestjs/common';
import sharp from 'sharp';
import { APP_CONFIG, type AppConfig } from '../../config/app.config.js';
import { MinioStorageService } from './minio-storage.service.js';
import { VideoProcessorService } from './video-processor.service.js';

export const MAX_IMAGE_SIZE_BYTES = 10 * 1024 * 1024;
export const MAX_VIDEO_SIZE_BYTES = 25 * 1024 * 1024;
const THUMBNAIL_SIZE_PX = 320;

const IMAGE_MIME_TO_EXT: Record<string, string> = {
  'image/jpeg': 'jpg',
  'image/png': 'png',
  'image/webp': 'webp',
};

const VIDEO_MIME_TO_EXT: Record<string, string> = {
  'video/mp4': 'mp4',
  'video/quicktime': 'mov',
  'video/webm': 'webm',
};

export interface UploadedMediaResult {
  url: string;
  thumbnailUrl: string;
  mediaType: 'image' | 'video';
  mimeType: string;
  size: number;
  durationSec?: number;
}

export interface UploadedFileInput {
  mimetype: string;
  size: number;
  buffer: Buffer;
}

export function createThumbnailBuffer(input: Buffer): Promise<Buffer> {
  return sharp(input)
    .rotate()
    .resize(THUMBNAIL_SIZE_PX, THUMBNAIL_SIZE_PX, {
      fit: 'cover',
      position: 'centre',
    })
    .webp({ quality: 80 })
    .toBuffer();
}

function hasValidMagicBytes(buf: Buffer, mime: string): boolean {
  if (buf.length < 12) return false;
  if (mime === 'image/jpeg') {
    return buf[0] === 0xff && buf[1] === 0xd8 && buf[2] === 0xff;
  }
  if (mime === 'image/png') {
    return (
      buf[0] === 0x89 && buf[1] === 0x50 && buf[2] === 0x4e && buf[3] === 0x47
    );
  }
  if (mime === 'image/webp') {
    return (
      buf.subarray(0, 4).toString('ascii') === 'RIFF' &&
      buf.subarray(8, 12).toString('ascii') === 'WEBP'
    );
  }
  if (mime === 'video/mp4' || mime === 'video/quicktime') {
    return buf.subarray(4, 8).toString('ascii') === 'ftyp';
  }
  if (mime === 'video/webm') {
    return (
      buf[0] === 0x1a && buf[1] === 0x45 && buf[2] === 0xdf && buf[3] === 0xa3
    );
  }
  return false;
}

@Injectable()
export class MediaService {
  private readonly maxVideoSeconds: number;

  constructor(
    @Inject(APP_CONFIG) config: AppConfig,
    private readonly storage: MinioStorageService,
    private readonly videoProcessor: VideoProcessorService,
  ) {
    this.maxVideoSeconds = config.mediaMaxVideoSeconds;
  }

  async uploadFile(file?: UploadedFileInput): Promise<UploadedMediaResult> {
    if (!file?.buffer?.length) {
      throw new BadRequestException('File upload is required');
    }

    const mimeType = file.mimetype.trim().toLowerCase();
    const imageExt = IMAGE_MIME_TO_EXT[mimeType];
    const videoExt = VIDEO_MIME_TO_EXT[mimeType];
    if (!imageExt && !videoExt) {
      throw new BadRequestException(
        'Định dạng không hỗ trợ. Chỉ chấp nhận ảnh (JPEG, PNG, WebP) hoặc video (MP4, MOV, WebM).',
      );
    }
    if (!hasValidMagicBytes(file.buffer, mimeType)) {
      throw new BadRequestException(
        'Nội dung file không khớp với định dạng khai báo.',
      );
    }

    if (imageExt) {
      if (file.size > MAX_IMAGE_SIZE_BYTES) {
        throw new BadRequestException('Dung lượng ảnh tối đa là 10MB.');
      }
      const id = randomUUID();
      const thumbBuffer = await createThumbnailBuffer(file.buffer);
      const [url, thumbnailUrl] = await Promise.all([
        this.storage.uploadObject(
          `uploads/images/${id}.${imageExt}`,
          file.buffer,
          mimeType,
        ),
        this.storage.uploadObject(
          `uploads/thumbs/${id}.webp`,
          thumbBuffer,
          'image/webp',
        ),
      ]);
      return {
        url,
        thumbnailUrl,
        mediaType: 'image',
        mimeType,
        size: file.size,
      };
    }

    if (file.size > MAX_VIDEO_SIZE_BYTES) {
      throw new BadRequestException('Dung lượng video tối đa là 25MB.');
    }

    const id = randomUUID();
    const tempPath = join(tmpdir(), `iqn-video-${id}.${videoExt}`);
    try {
      await writeFile(tempPath, file.buffer);
      let durationSec: number;
      try {
        durationSec = await this.videoProcessor.probeDurationSeconds(tempPath);
      } catch {
        throw new BadRequestException(
          'Không thể đọc thông tin thời lượng video.',
        );
      }
      if (durationSec > this.maxVideoSeconds) {
        throw new BadRequestException(
          `Video vượt quá thời lượng cho phép (tối đa ${this.maxVideoSeconds} giây).`,
        );
      }
      const thumbBuffer =
        await this.videoProcessor.extractThumbnailBuffer(tempPath);
      const [url, thumbnailUrl] = await Promise.all([
        this.storage.uploadObject(
          `uploads/videos/${id}.${videoExt}`,
          file.buffer,
          mimeType,
        ),
        this.storage.uploadObject(
          `uploads/thumbs/${id}.webp`,
          thumbBuffer,
          'image/webp',
        ),
      ]);
      return {
        url,
        thumbnailUrl,
        mediaType: 'video',
        mimeType,
        size: file.size,
        durationSec: Math.round(durationSec * 10) / 10,
      };
    } finally {
      await rm(tempPath, { force: true });
    }
  }
}
