import {
  CreateBucketCommand,
  HeadBucketCommand,
  PutBucketPolicyCommand,
  PutObjectCommand,
  S3Client,
} from '@aws-sdk/client-s3';
import {
  Inject,
  Injectable,
  ServiceUnavailableException,
} from '@nestjs/common';
import { APP_CONFIG, type AppConfig } from '../../config/app.config.js';

@Injectable()
export class MinioStorageService {
  private readonly s3Client: S3Client | null;
  private readonly bucket: string;
  private readonly publicBaseUrl: string;
  private bucketEnsured = false;
  private ensureBucketPromise: Promise<void> | null = null;

  constructor(@Inject(APP_CONFIG) config: AppConfig) {
    this.bucket = config.minioBucket ?? 'iquynhon-media';
    const endpoint = config.minioEndpoint?.replace(/\/+$/, '');
    this.publicBaseUrl = (config.minioPublicUrl ?? endpoint ?? '').replace(
      /\/+$/,
      '',
    );

    if (!endpoint || !config.minioAccessKey || !config.minioSecretKey) {
      this.s3Client = null;
      return;
    }

    this.s3Client = new S3Client({
      endpoint,
      region: 'us-east-1',
      forcePathStyle: true,
      credentials: {
        accessKeyId: config.minioAccessKey,
        secretAccessKey: config.minioSecretKey,
      },
    });
  }

  private getClient(): S3Client {
    if (!this.s3Client) {
      throw new ServiceUnavailableException(
        'MinIO object storage is not configured.',
      );
    }
    return this.s3Client;
  }

  async ensureBucket(): Promise<void> {
    if (this.bucketEnsured) {
      return;
    }
    if (this.ensureBucketPromise) {
      return this.ensureBucketPromise;
    }

    this.ensureBucketPromise = this.initBucket().finally(() => {
      this.ensureBucketPromise = null;
    });
    return this.ensureBucketPromise;
  }

  private async initBucket(): Promise<void> {
    const client = this.getClient();
    let exists = true;
    try {
      await client.send(new HeadBucketCommand({ Bucket: this.bucket }));
    } catch {
      exists = false;
    }

    if (!exists) {
      try {
        await client.send(new CreateBucketCommand({ Bucket: this.bucket }));
      } catch (err) {
        const name = (err as { name?: string })?.name;
        if (
          name !== 'BucketAlreadyOwnedByYou' &&
          name !== 'BucketAlreadyExists'
        ) {
          throw err;
        }
      }
      const publicReadPolicy = {
        Version: '2012-10-17',
        Statement: [
          {
            Effect: 'Allow',
            Principal: { AWS: ['*'] },
            Action: ['s3:GetObject'],
            Resource: [`arn:aws:s3:::${this.bucket}/uploads/*`],
          },
        ],
      };
      await client.send(
        new PutBucketPolicyCommand({
          Bucket: this.bucket,
          Policy: JSON.stringify(publicReadPolicy),
        }),
      );
    }

    this.bucketEnsured = true;
  }

  async uploadObject(
    key: string,
    body: Buffer,
    contentType: string,
  ): Promise<string> {
    await this.ensureBucket();
    const client = this.getClient();

    await client.send(
      new PutObjectCommand({
        Bucket: this.bucket,
        Key: key,
        Body: body,
        ContentType: contentType,
      }),
    );

    return `${this.publicBaseUrl}/${this.bucket}/${key}`;
  }
}
