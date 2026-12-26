// TODO: Integrate @nestjs/config and schema validation (Joi / Zod / class-validator).
export interface AppConfig {
  port: number;
  nodeEnv: string;
  apiPrefix: string;
}

export function loadAppConfig(): AppConfig {
  const rawPort = Number.parseInt(process.env.PORT ?? '', 10);
  const port = Number.isNaN(rawPort) ? 3000 : rawPort;

  return {
    port,
    nodeEnv: process.env.NODE_ENV ?? 'development',
    apiPrefix: process.env.API_PREFIX ?? 'api',
  };
}
