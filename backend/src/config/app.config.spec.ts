import { loadAppConfig } from './app.config.js';

describe('loadAppConfig', () => {
  it('returns default values when env is empty', () => {
    const config = loadAppConfig({});

    expect(config).toEqual({
      port: 3000,
      nodeEnv: 'development',
      apiPrefix: 'api',
      corsOrigin: '*',
      swaggerEnabled: true,
      databaseUrl: undefined,
      minioEndpoint: undefined,
      minioPublicUrl: undefined,
      minioAccessKey: undefined,
      minioSecretKey: undefined,
      minioBucket: undefined,
      mediaMaxVideoSeconds: 15,
      jwtAccessSecret:
        'dev-only-jwt-access-secret-change-in-production-32chars',
      jwtAccessExpiresIn: '15m',
      jwtRefreshExpiresInDays: 7,
    });
  });

  it('parses valid explicit environment variables', () => {
    const config = loadAppConfig({
      NODE_ENV: 'production',
      PORT: '8080',
      API_PREFIX: 'v1',
      CORS_ORIGIN: 'https://iquynhon.vn,http://localhost:3000',
      SWAGGER_ENABLED: 'false',
      DATABASE_URL: 'postgresql://iquynhon:secret@localhost:5432/iquynhon',
      MINIO_ENDPOINT: 'http://localhost:9000',
      MINIO_PUBLIC_URL: 'https://cdn.iquynhon.vn',
      MINIO_ACCESS_KEY: 'minio',
      MINIO_SECRET_KEY: 'minio-secret',
      MINIO_BUCKET: 'iquynhon-media',
      MEDIA_MAX_VIDEO_SECONDS: '20',
      JWT_ACCESS_SECRET: 'super-secret-production-signing-key-value-12345',
      JWT_ACCESS_EXPIRES_IN: '30m',
      JWT_REFRESH_EXPIRES_IN_DAYS: '14',
    });

    expect(config).toEqual({
      port: 8080,
      nodeEnv: 'production',
      apiPrefix: 'v1',
      corsOrigin: 'https://iquynhon.vn,http://localhost:3000',
      swaggerEnabled: false,
      databaseUrl: 'postgresql://iquynhon:secret@localhost:5432/iquynhon',
      minioEndpoint: 'http://localhost:9000',
      minioPublicUrl: 'https://cdn.iquynhon.vn',
      minioAccessKey: 'minio',
      minioSecretKey: 'minio-secret',
      minioBucket: 'iquynhon-media',
      mediaMaxVideoSeconds: 20,
      jwtAccessSecret: 'super-secret-production-signing-key-value-12345',
      jwtAccessExpiresIn: '30m',
      jwtRefreshExpiresInDays: 14,
    });
  });

  it('throws on non-numeric PORT', () => {
    expect(() => loadAppConfig({ PORT: 'abc' })).toThrow(/PORT/i);
  });

  it('throws on out-of-range PORT', () => {
    expect(() => loadAppConfig({ PORT: '99999' })).toThrow(/PORT/i);
  });

  it('throws on invalid NODE_ENV', () => {
    expect(() => loadAppConfig({ NODE_ENV: 'staging' })).toThrow(/NODE_ENV/i);
  });

  it('throws on malformed DATABASE_URL', () => {
    expect(() => loadAppConfig({ DATABASE_URL: 'not-a-valid-url' })).toThrow(
      /DATABASE_URL/i,
    );
  });

  it('throws in production when JWT_ACCESS_SECRET is missing', () => {
    expect(() => loadAppConfig({ NODE_ENV: 'production' })).toThrow(
      /JWT_ACCESS_SECRET/i,
    );
  });

  it('throws in production when JWT_ACCESS_SECRET is shorter than 32 characters', () => {
    expect(() =>
      loadAppConfig({
        NODE_ENV: 'production',
        JWT_ACCESS_SECRET: 'too-short-secret',
      }),
    ).toThrow(/JWT_ACCESS_SECRET/i);
  });

  it('throws on invalid JWT_ACCESS_EXPIRES_IN format', () => {
    expect(() => loadAppConfig({ JWT_ACCESS_EXPIRES_IN: '15min' })).toThrow(
      /JWT_ACCESS_EXPIRES_IN/i,
    );
    expect(() => loadAppConfig({ JWT_ACCESS_EXPIRES_IN: '0m' })).toThrow(
      /JWT_ACCESS_EXPIRES_IN/i,
    );
  });

  it('throws on out-of-range JWT_REFRESH_EXPIRES_IN_DAYS', () => {
    expect(() => loadAppConfig({ JWT_REFRESH_EXPIRES_IN_DAYS: '0' })).toThrow(
      /JWT_REFRESH_EXPIRES_IN_DAYS/i,
    );
    expect(() => loadAppConfig({ JWT_REFRESH_EXPIRES_IN_DAYS: '91' })).toThrow(
      /JWT_REFRESH_EXPIRES_IN_DAYS/i,
    );
  });
});
