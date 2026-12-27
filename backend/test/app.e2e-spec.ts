import { INestApplication } from '@nestjs/common';
import { Test, TestingModule } from '@nestjs/testing';
import request from 'supertest';
import type { App } from 'supertest/types';
import { AppModule } from './../src/app.module.js';
import { configureApp } from './../src/app.setup.js';
import { APP_CONFIG, type AppConfig } from './../src/config/app.config.js';

describe('App (e2e)', () => {
  let app: INestApplication<App>;

  beforeEach(async () => {
    const moduleFixture: TestingModule = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();

    app = moduleFixture.createNestApplication();
    const config = app.get<AppConfig>(APP_CONFIG);
    configureApp(app, config);
    await app.init();
  });

  it('GET /api/health returns enveloped health status', async () => {
    const res = await request(app.getHttpServer())
      .get('/api/health')
      .expect(200);

    expect(res.body).toEqual({
      success: true,
      data: {
        status: 'ok',
        database: expect.stringMatching(/^(up|not_configured|down)$/),
      },
      timestamp: expect.any(String),
    });
  });

  it('GET /api/does-not-exist returns unified 404 error envelope', async () => {
    const res = await request(app.getHttpServer())
      .get('/api/does-not-exist')
      .expect(404);

    expect(res.body).toMatchObject({
      success: false,
      statusCode: 404,
      path: '/api/does-not-exist',
      timestamp: expect.any(String),
    });
  });

  it('GET /docs-json returns OpenAPI 3.0 specification', async () => {
    const res = await request(app.getHttpServer())
      .get('/docs-json')
      .expect(200);

    expect(res.body.openapi).toMatch(/^3\./);
    expect(res.body.info.title).toBe('IQuyNhon API');
  });

  afterEach(async () => {
    await app.close();
  });
});
