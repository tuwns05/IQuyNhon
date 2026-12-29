import { Module } from '@nestjs/common';
import { MediaController } from './media.controller.js';
import { MediaService } from './media.service.js';
import { MinioStorageService } from './minio-storage.service.js';
import { VideoProcessorService } from './video-processor.service.js';

@Module({
  controllers: [MediaController],
  providers: [MinioStorageService, VideoProcessorService, MediaService],
  exports: [MediaService, MinioStorageService],
})
export class MediaModule {}
