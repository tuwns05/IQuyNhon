import { Module } from '@nestjs/common';
import { AppController } from './app.controller.js';
import { AppService } from './app.service.js';
import { AppConfigModule } from './config/config.module.js';
import { DatabaseModule } from './database/database.module.js';
import { AgenciesModule } from './modules/agencies/agencies.module.js';
import { AgencyTasksModule } from './modules/agency-tasks/agency-tasks.module.js';
import { AuthModule } from './modules/auth/auth.module.js';
import { CategoriesModule } from './modules/categories/categories.module.js';
import { FeedModule } from './modules/feed/feed.module.js';
import { GeoModule } from './modules/geo/geo.module.js';
import { JobsModule } from './modules/jobs/jobs.module.js';
import { MediaModule } from './modules/media/media.module.js';
import { NewsModule } from './modules/news/news.module.js';
import { NotificationsModule } from './modules/notifications/notifications.module.js';
import { ReportsModule } from './modules/reports/reports.module.js';
import { UsersModule } from './modules/users/users.module.js';

@Module({
  imports: [
    AppConfigModule,
    DatabaseModule,
    AgenciesModule,
    AgencyTasksModule,
    AuthModule,
    UsersModule,
    CategoriesModule,
    ReportsModule,
    FeedModule,
    MediaModule,
    NewsModule,
    GeoModule,
    NotificationsModule,
    JobsModule,
  ],
  controllers: [AppController],
  providers: [AppService],
})
export class AppModule {}
