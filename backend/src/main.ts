import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module.js';
import { loadAppConfig } from './config/app.config.js';

async function bootstrap() {
  const config = loadAppConfig();
  const app = await NestFactory.create(AppModule);

  // TODO: Enable global prefix when API versioning/routing is finalized:
  // app.setGlobalPrefix(config.apiPrefix);
  // TODO: Register global ValidationPipe, exception filters, interceptors, CORS, and Swagger.

  await app.listen(config.port);
}
await bootstrap();
