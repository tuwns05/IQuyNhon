import { Global, Module } from '@nestjs/common';
import dotenv from 'dotenv';
import { APP_CONFIG, loadAppConfig } from './app.config.js';

@Global()
@Module({
  providers: [
    {
      provide: APP_CONFIG,
      useFactory: () => {
        dotenv.config({ quiet: true });
        return loadAppConfig(process.env);
      },
    },
  ],
  exports: [APP_CONFIG],
})
export class AppConfigModule {}
