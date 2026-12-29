import { INestApplication } from '@nestjs/common';
import { Test, TestingModule } from '@nestjs/testing';
import sharp from 'sharp';
import request from 'supertest';
import type { App } from 'supertest/types';
import { AppModule } from './../src/app.module.js';
import { configureApp } from './../src/app.setup.js';
import { APP_CONFIG, type AppConfig } from './../src/config/app.config.js';
import { TokenService } from './../src/modules/auth/token.service.js';
import { FeedRepository } from './../src/modules/feed/feed.repository.js';
import { GeoRepository } from './../src/modules/geo/geo.repository.js';
import { MinioStorageService } from './../src/modules/media/minio-storage.service.js';
import { VideoProcessorService } from './../src/modules/media/video-processor.service.js';

describe('Geo, Media & Feed APIs (e2e)', () => {
  let app: INestApplication<App>;
  let tokenService: TokenService;

  const mockGeoRepo = {
    findNearbyActiveReports: vi.fn().mockResolvedValue([]),
  };

  const mockFeedRepo = {
    findFeedReports: vi.fn().mockResolvedValue({
      items: [],
      total: 0,
      statusCounts: { IN_PROGRESS: 2, RESOLVED: 1 },
    }),
    findMapMarkers: vi.fn().mockResolvedValue({
      items: [],
      totalInBounds: 0,
      truncated: false,
    }),
  };

  const mockStorage = {
    uploadObject: vi
      .fn()
      .mockImplementation(
        async (key: string) => `http://localhost:9000/iquynhon-media/${key}`,
      ),
  };

  const mockVideoProcessor = {
    probeDurationSeconds: vi.fn().mockResolvedValue(10),
    extractThumbnailBuffer: vi
      .fn()
      .mockResolvedValue(Buffer.from('RIFF1234WEBP')),
  };

  beforeAll(async () => {
    const testConfig: AppConfig = {
      port: 3000,
      nodeEnv: 'test',
      apiPrefix: 'api',
      corsOrigin: '*',
      swaggerEnabled: false,
      databaseUrl: undefined,
      minioEndpoint: 'http://localhost:9000',
      minioPublicUrl: 'http://localhost:9000',
      minioAccessKey: 'test',
      minioSecretKey: 'test',
      minioBucket: 'iquynhon-media',
      mediaMaxVideoSeconds: 15,
      jwtAccessSecret: 'test-only-jwt-secret-at-least-32-characters-long',
      jwtAccessExpiresIn: '15m',
      jwtRefreshExpiresInDays: 7,
    };

    const moduleFixture: TestingModule = await Test.createTestingModule({
      imports: [AppModule],
    })
      .overrideProvider(APP_CONFIG)
      .useValue(testConfig)
      .overrideProvider(GeoRepository)
      .useValue(mockGeoRepo)
      .overrideProvider(FeedRepository)
      .useValue(mockFeedRepo)
      .overrideProvider(MinioStorageService)
      .useValue(mockStorage)
      .overrideProvider(VideoProcessorService)
      .useValue(mockVideoProcessor)
      .compile();

    app = moduleFixture.createNestApplication();
    configureApp(app, testConfig);
    await app.init();

    tokenService = moduleFixture.get(TokenService);
  });

  beforeEach(() => {
    vi.clearAllMocks();
  });

  afterAll(async () => {
    await app.close();
  });

  it('GET /api/geo/boundary is public and returns 6 Quy Nhon wards', async () => {
    const res = await request(app.getHttpServer())
      .get('/api/geo/boundary')
      .expect(200);

    expect(res.body.success).toBe(true);
    expect(res.body.data.wards).toHaveLength(6);
    expect(res.body.data.center).toBeDefined();
    expect(res.body.data.bounds).toBeDefined();
  });

  it('POST /api/geo/reverse resolves ward inside Quy Nhon and rejects coordinates outside with 400', async () => {
    const { accessToken: token } = await tokenService.signAccessToken({
      id: 10,
      role: 'citizen',
      agencyId: null,
      managedWard: null,
    });

    const okRes = await request(app.getHttpServer())
      .post('/api/geo/reverse')
      .set('Authorization', `Bearer ${token}`)
      .send({ lat: 13.779, lng: 109.233 })
      .expect(200);

    expect(okRes.body.data.wardName).toBe('Quy Nhơn');
    expect(okRes.body.data.isWithinQuyNhon).toBe(true);

    await request(app.getHttpServer())
      .post('/api/geo/reverse')
      .set('Authorization', `Bearer ${token}`)
      .send({ lat: 21.0285, lng: 105.8542 })
      .expect(400);
  });

  it('POST /api/media/upload uploads image and returns url + thumbnailUrl', async () => {
    const { accessToken: token } = await tokenService.signAccessToken({
      id: 10,
      role: 'citizen',
      agencyId: null,
      managedWard: null,
    });

    const pngBuffer = await sharp({
      create: {
        width: 200,
        height: 200,
        channels: 3,
        background: { r: 14, g: 124, b: 91 },
      },
    })
      .png()
      .toBuffer();

    const res = await request(app.getHttpServer())
      .post('/api/media/upload')
      .set('Authorization', `Bearer ${token}`)
      .attach('file', pngBuffer, {
        filename: 'test.png',
        contentType: 'image/png',
      })
      .expect(201);

    expect(res.body.success).toBe(true);
    expect(res.body.data.mediaType).toBe('image');
    expect(res.body.data.url).toContain('/uploads/images/');
    expect(res.body.data.thumbnailUrl).toContain('/uploads/thumbs/');
  });

  it('GET /api/feed/reports hides PENDING for citizen but allows dispatcher', async () => {
    const { accessToken: citizenToken } = await tokenService.signAccessToken({
      id: 10,
      role: 'citizen',
      agencyId: null,
      managedWard: null,
    });

    await request(app.getHttpServer())
      .get('/api/feed/reports?status=PENDING')
      .set('Authorization', `Bearer ${citizenToken}`)
      .expect(200);

    expect(mockFeedRepo.findFeedReports).toHaveBeenCalledWith(
      expect.objectContaining({
        visibleStatuses: [],
      }),
    );

    vi.clearAllMocks();

    const { accessToken: dispatcherToken } = await tokenService.signAccessToken(
      {
        id: 1,
        role: 'dispatcher',
        agencyId: null,
        managedWard: 'Quy Nhơn',
      },
    );

    await request(app.getHttpServer())
      .get('/api/feed/reports?status=PENDING')
      .set('Authorization', `Bearer ${dispatcherToken}`)
      .expect(200);

    expect(mockFeedRepo.findFeedReports).toHaveBeenCalledWith(
      expect.objectContaining({
        visibleStatuses: ['PENDING'],
      }),
    );
  });

  it('GET /api/feed/map validates bbox and hides PENDING for citizen', async () => {
    const { accessToken: citizenToken } = await tokenService.signAccessToken({
      id: 10,
      role: 'citizen',
      agencyId: null,
      managedWard: null,
    });

    await request(app.getHttpServer())
      .get('/api/feed/map?minLat=13.9&minLng=109.1&maxLat=13.7&maxLng=109.3')
      .set('Authorization', `Bearer ${citizenToken}`)
      .expect(400);

    const res = await request(app.getHttpServer())
      .get('/api/feed/map?minLat=13.7&minLng=109.15&maxLat=13.85&maxLng=109.3')
      .set('Authorization', `Bearer ${citizenToken}`)
      .expect(200);

    expect(res.body.success).toBe(true);
    expect(mockFeedRepo.findMapMarkers).toHaveBeenCalledWith(
      expect.objectContaining({
        minLat: 13.7,
        maxLat: 13.85,
        visibleStatuses: expect.not.arrayContaining(['PENDING']),
      }),
    );
  });
});
