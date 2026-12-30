import { z } from 'zod';

export const APP_CONFIG = Symbol('APP_CONFIG');

const DEV_DEFAULT_JWT_ACCESS_SECRET =
  'dev-only-jwt-access-secret-change-in-production-32chars';

const nodeEnvSchema = z.enum(['development', 'test', 'production']);

const optionalNonEmptyString = z.preprocess((value) => {
  if (typeof value !== 'string') {
    return value;
  }
  const trimmed = value.trim();
  return trimmed === '' ? undefined : trimmed;
}, z.string().min(1).optional());

const envSchema = z
  .object({
    NODE_ENV: z.preprocess(
      (value) => (value === '' || value === undefined ? 'development' : value),
      nodeEnvSchema,
    ),
    PORT: z.preprocess((value) => {
      if (value === '' || value === undefined) {
        return 3000;
      }
      if (typeof value === 'string' && !/^\d+$/.test(value.trim())) {
        return Number.NaN;
      }
      return Number(value);
    }, z.number().int().min(1).max(65535)),
    API_PREFIX: z.preprocess(
      (value) => (value === '' || value === undefined ? 'api' : value),
      z.string().trim().min(1),
    ),
    CORS_ORIGIN: z.preprocess(
      (value) => (value === '' || value === undefined ? '*' : value),
      z.string().trim().min(1),
    ),
    SWAGGER_ENABLED: z.preprocess((value) => {
      if (value === '' || value === undefined) {
        return true;
      }
      if (typeof value === 'boolean') {
        return value;
      }
      if (typeof value === 'string') {
        const normalized = value.trim().toLowerCase();
        if (normalized === 'true' || normalized === '1') {
          return true;
        }
        if (normalized === 'false' || normalized === '0') {
          return false;
        }
      }
      return value;
    }, z.boolean()),
    DATABASE_URL: z.preprocess((value) => {
      if (typeof value !== 'string') {
        return value;
      }
      const trimmed = value.trim();
      return trimmed === '' ? undefined : trimmed;
    }, z.string().url().optional()),
    MINIO_ENDPOINT: optionalNonEmptyString,
    MINIO_PUBLIC_URL: optionalNonEmptyString,
    MINIO_ACCESS_KEY: optionalNonEmptyString,
    MINIO_SECRET_KEY: optionalNonEmptyString,
    MINIO_BUCKET: optionalNonEmptyString,
    MEDIA_MAX_VIDEO_SECONDS: z.preprocess((value) => {
      if (value === '' || value === undefined) {
        return 15;
      }
      if (typeof value === 'string' && !/^\d+$/.test(value.trim())) {
        return Number.NaN;
      }
      return Number(value);
    }, z.number().int().min(1).max(120)),
    JWT_ACCESS_SECRET: optionalNonEmptyString,
    JWT_ACCESS_EXPIRES_IN: z.preprocess(
      (value) => (value === '' || value === undefined ? '15m' : value),
      z
        .string()
        .trim()
        .regex(
          /^[1-9]\d*(s|m|h|d)$/,
          'JWT_ACCESS_EXPIRES_IN must match <positive-number><s|m|h|d> (e.g. 15m)',
        ),
    ),
    JWT_REFRESH_EXPIRES_IN_DAYS: z.preprocess((value) => {
      if (value === '' || value === undefined) {
        return 7;
      }
      if (typeof value === 'string' && !/^\d+$/.test(value.trim())) {
        return Number.NaN;
      }
      return Number(value);
    }, z.number().int().min(1).max(90)),
  })
  .superRefine((data, ctx) => {
    if (data.NODE_ENV === 'production') {
      if (!data.JWT_ACCESS_SECRET || data.JWT_ACCESS_SECRET.length < 32) {
        ctx.addIssue({
          code: 'custom',
          path: ['JWT_ACCESS_SECRET'],
          message:
            'JWT_ACCESS_SECRET is required and must be at least 32 characters in production',
        });
      }
    } else if (data.JWT_ACCESS_SECRET && data.JWT_ACCESS_SECRET.length < 32) {
      ctx.addIssue({
        code: 'custom',
        path: ['JWT_ACCESS_SECRET'],
        message: 'JWT_ACCESS_SECRET must be at least 32 characters',
      });
    }
  });

export interface AppConfig {
  port: number;
  nodeEnv: 'development' | 'test' | 'production';
  apiPrefix: string;
  corsOrigin: string;
  swaggerEnabled: boolean;
  databaseUrl: string | undefined;
  minioEndpoint: string | undefined;
  minioPublicUrl: string | undefined;
  minioAccessKey: string | undefined;
  minioSecretKey: string | undefined;
  minioBucket: string | undefined;
  mediaMaxVideoSeconds: number;
  jwtAccessSecret: string;
  jwtAccessExpiresIn: string;
  jwtRefreshExpiresInDays: number;
}

export function loadAppConfig(env: NodeJS.ProcessEnv = process.env): AppConfig {
  const parsed = envSchema.safeParse(env);

  if (!parsed.success) {
    const details = parsed.error.issues
      .map((issue) => `${issue.path.join('.') || 'env'}: ${issue.message}`)
      .join('; ');
    throw new Error(`Invalid environment configuration: ${details}`);
  }

  return {
    port: parsed.data.PORT,
    nodeEnv: parsed.data.NODE_ENV,
    apiPrefix: parsed.data.API_PREFIX,
    corsOrigin: parsed.data.CORS_ORIGIN,
    swaggerEnabled: parsed.data.SWAGGER_ENABLED,
    databaseUrl: parsed.data.DATABASE_URL,
    minioEndpoint: parsed.data.MINIO_ENDPOINT,
    minioPublicUrl: parsed.data.MINIO_PUBLIC_URL,
    minioAccessKey: parsed.data.MINIO_ACCESS_KEY,
    minioSecretKey: parsed.data.MINIO_SECRET_KEY,
    minioBucket: parsed.data.MINIO_BUCKET,
    mediaMaxVideoSeconds: parsed.data.MEDIA_MAX_VIDEO_SECONDS,
    jwtAccessSecret:
      parsed.data.JWT_ACCESS_SECRET ?? DEV_DEFAULT_JWT_ACCESS_SECRET,
    jwtAccessExpiresIn: parsed.data.JWT_ACCESS_EXPIRES_IN,
    jwtRefreshExpiresInDays: parsed.data.JWT_REFRESH_EXPIRES_IN_DAYS,
  };
}
