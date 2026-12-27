import { INestApplication } from '@nestjs/common';
import { Test, TestingModule } from '@nestjs/testing';
import request from 'supertest';
import type { App } from 'supertest/types';
import { AppModule } from './../src/app.module.js';
import { configureApp } from './../src/app.setup.js';
import { APP_CONFIG, type AppConfig } from './../src/config/app.config.js';
import { AgenciesRepository } from './../src/modules/agencies/agencies.repository.js';
import { AuthRepository } from './../src/modules/auth/auth.repository.js';
import { TokenService } from './../src/modules/auth/token.service.js';
import { CategoriesRepository } from './../src/modules/categories/categories.repository.js';
import { UsersRepository } from './../src/modules/users/users.repository.js';

describe('Auth & RBAC (e2e)', () => {
  let app: INestApplication<App>;
  let tokenService: TokenService;

  const mockAgenciesRepo = {
    findActive: vi.fn().mockResolvedValue([
      {
        id: 1,
        code: 'ENV',
        name: 'Môi trường đô thị',
        hotline: null,
        isActive: true,
        createdAt: new Date('2026-12-27T00:00:00.000Z'),
      },
    ]),
    findAll: vi.fn().mockResolvedValue([]),
    findById: vi.fn().mockResolvedValue({
      id: 1,
      code: 'ENV',
      name: 'Môi trường đô thị',
      hotline: null,
      isActive: true,
      createdAt: new Date('2026-12-27T00:00:00.000Z'),
    }),
    update: vi.fn(),
  };

  const mockCategoriesRepo = {
    findAllWithAgency: vi.fn().mockResolvedValue([]),
    findByIdWithAgency: vi.fn().mockResolvedValue({
      id: 10,
      name: 'Hạ tầng số',
      defaultAgencyId: 1,
      defaultAgency: { id: 1, code: 'ENV', name: 'Môi trường đô thị' },
    }),
    findByName: vi.fn().mockResolvedValue(null),
    create: vi
      .fn()
      .mockResolvedValue({ id: 10, name: 'Hạ tầng số', defaultAgencyId: 1 }),
    update: vi.fn(),
  };

  const sampleUser = {
    id: 100,
    fullName: 'Người dân mẫu',
    phone: '0900000010',
    email: 'citizen@iquynhon.vn',
    passwordHash: 'never-expose-this-hash',
    role: 'citizen' as const,
    agencyId: null,
    managedWard: null,
    homeWard: 'Quy Nhơn',
    phoneVerifiedAt: null,
    urgentBlockedUntil: null,
    isActive: true,
    fcmToken: null,
    createdAt: new Date('2026-12-27T00:00:00.000Z'),
  };

  const mockAuthRepo = {
    findUserByPhoneOrEmail: vi.fn(),
    findUserByIdWithAgency: vi
      .fn()
      .mockResolvedValue({ user: sampleUser, agency: null }),
    createUser: vi.fn(),
    insertRefreshToken: vi.fn(),
    findRefreshTokenByHash: vi.fn(),
    rotateRefreshToken: vi.fn(),
    revokeRefreshTokenByHashForUser: vi.fn(),
    revokeTokenFamily: vi.fn(),
    revokeAllActiveTokensForUser: vi.fn(),
    updatePasswordAndRevokeTokens: vi.fn(),
  };

  const mockUsersRepo = {
    findManyPaginated: vi.fn().mockResolvedValue({ items: [], total: 0 }),
    findByIdWithAgency: vi
      .fn()
      .mockResolvedValue({ user: sampleUser, agency: null }),
    findByPhoneOrEmail: vi.fn(),
    create: vi.fn(),
    update: vi.fn().mockResolvedValue(sampleUser),
    updateAndRevokeTokens: vi.fn(),
  };

  beforeEach(async () => {
    vi.clearAllMocks();
    const moduleFixture: TestingModule = await Test.createTestingModule({
      imports: [AppModule],
    })
      .overrideProvider(AgenciesRepository)
      .useValue(mockAgenciesRepo)
      .overrideProvider(CategoriesRepository)
      .useValue(mockCategoriesRepo)
      .overrideProvider(AuthRepository)
      .useValue(mockAuthRepo)
      .overrideProvider(UsersRepository)
      .useValue(mockUsersRepo)
      .compile();

    app = moduleFixture.createNestApplication();
    const config = app.get<AppConfig>(APP_CONFIG);
    configureApp(app, config);
    await app.init();
    tokenService = app.get(TokenService);
  });

  afterEach(async () => {
    await app.close();
  });

  it('serves @Public() routes without Bearer token', async () => {
    await request(app.getHttpServer()).get('/api/health').expect(200);
    await request(app.getHttpServer()).get('/api/agencies').expect(200);
    await request(app.getHttpServer()).get('/api/categories').expect(200);
  });

  it('rejects protected routes with 401 when unauthenticated', async () => {
    await request(app.getHttpServer()).get('/api/auth/me').expect(401);
    await request(app.getHttpServer()).get('/api/agencies/manage').expect(401);
    await request(app.getHttpServer()).get('/api/users').expect(401);
    await request(app.getHttpServer())
      .post('/api/categories')
      .send({ name: 'Test' })
      .expect(401);
  });

  it('allows citizen on /auth/me and /users/me without leaking passwordHash, blocks dispatcher routes with 403', async () => {
    const { accessToken } = await tokenService.signAccessToken({
      id: 100,
      role: 'citizen',
      agencyId: null,
      managedWard: null,
    });

    const meRes = await request(app.getHttpServer())
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${accessToken}`)
      .expect(200);
    expect(meRes.body.data.email).toBe('citizen@iquynhon.vn');
    expect('passwordHash' in meRes.body.data).toBe(false);

    await request(app.getHttpServer())
      .patch('/api/users/me')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ homeWard: 'Quy Nhơn Bắc' })
      .expect(200);
    expect(mockUsersRepo.update).toHaveBeenCalledWith(100, {
      homeWard: 'Quy Nhơn Bắc',
    });

    await request(app.getHttpServer())
      .get('/api/agencies/manage')
      .set('Authorization', `Bearer ${accessToken}`)
      .expect(403);
    await request(app.getHttpServer())
      .get('/api/users')
      .set('Authorization', `Bearer ${accessToken}`)
      .expect(403);
  });

  it('parses ?isActive=false as boolean false on /api/agencies/manage for dispatcher', async () => {
    const { accessToken } = await tokenService.signAccessToken({
      id: 1,
      role: 'dispatcher',
      agencyId: null,
      managedWard: 'Quy Nhơn',
    });

    await request(app.getHttpServer())
      .get('/api/agencies/manage?isActive=false')
      .set('Authorization', `Bearer ${accessToken}`)
      .expect(200);

    expect(mockAgenciesRepo.findAll).toHaveBeenCalledWith(false);
  });

  it('allows dispatcher to create category and validates invalid payloads with 400', async () => {
    const { accessToken } = await tokenService.signAccessToken({
      id: 1,
      role: 'dispatcher',
      agencyId: null,
      managedWard: 'Quy Nhơn',
    });

    await request(app.getHttpServer())
      .post('/api/categories')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ name: 'Hạ tầng số', defaultAgencyId: 1 })
      .expect(201);

    const invalidRes = await request(app.getHttpServer())
      .patch('/api/users/me')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ homeWard: 'Không tồn tại' })
      .expect(400);
    expect(invalidRes.body.success).toBe(false);
    expect(Array.isArray(invalidRes.body.errors)).toBe(true);
  });

  it('rejects explicit null on non-nullable fields and string booleans in JSON bodies', async () => {
    const { accessToken } = await tokenService.signAccessToken({
      id: 1,
      role: 'dispatcher',
      agencyId: null,
      managedWard: 'Quy Nhơn',
    });

    await request(app.getHttpServer())
      .patch('/api/agencies/1')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ name: null })
      .expect(400);

    await request(app.getHttpServer())
      .patch('/api/agencies/1')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ isActive: 'false' })
      .expect(400);

    await request(app.getHttpServer())
      .patch('/api/users/me')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ fullName: null })
      .expect(400);
  });

  it('exposes Auth, Agencies, Categories, and Users paths in Swagger /docs-json', async () => {
    const res = await request(app.getHttpServer())
      .get('/docs-json')
      .expect(200);
    const paths = Object.keys(res.body.paths as Record<string, unknown>);
    expect(paths).toEqual(
      expect.arrayContaining([
        '/api/auth/register',
        '/api/auth/login',
        '/api/auth/refresh',
        '/api/auth/logout',
        '/api/auth/change-password',
        '/api/auth/me',
        '/api/agencies',
        '/api/agencies/manage',
        '/api/categories',
        '/api/users/me',
        '/api/users',
      ]),
    );
  });
});
