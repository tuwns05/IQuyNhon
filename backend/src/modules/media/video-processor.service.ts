import { randomUUID } from 'node:crypto';
import { readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import ffmpegInstaller from '@ffmpeg-installer/ffmpeg';
import ffprobeInstaller from '@ffprobe-installer/ffprobe';
import { Injectable } from '@nestjs/common';
import ffmpeg from 'fluent-ffmpeg';
import { createThumbnailBuffer } from './media.service.js';

ffmpeg.setFfmpegPath(ffmpegInstaller.path);
ffmpeg.setFfprobePath(ffprobeInstaller.path);

@Injectable()
export class VideoProcessorService {
  probeDurationSeconds(filePath: string): Promise<number> {
    return new Promise((resolve, reject) => {
      ffmpeg.ffprobe(filePath, (err, metadata) => {
        if (err) return reject(err);
        const duration = metadata.format?.duration;
        if (typeof duration !== 'number' || Number.isNaN(duration)) {
          return reject(new Error('Could not determine video duration'));
        }
        resolve(duration);
      });
    });
  }

  async extractThumbnailBuffer(filePath: string): Promise<Buffer> {
    const filename = `iqn-thumb-${randomUUID()}.png`;
    const outFile = join(tmpdir(), filename);
    try {
      await new Promise<void>((resolve, reject) => {
        ffmpeg(filePath)
          .on('end', () => resolve())
          .on('error', (err) => reject(err))
          .screenshots({
            count: 1,
            timemarks: ['00:00:00.2'],
            filename,
            folder: tmpdir(),
          });
      });
      return await createThumbnailBuffer(await readFile(outFile));
    } finally {
      await rm(outFile, { force: true });
    }
  }
}
