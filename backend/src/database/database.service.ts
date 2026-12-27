import { Inject, Injectable, OnModuleDestroy } from '@nestjs/common';
import { drizzle, type NodePgDatabase } from 'drizzle-orm/node-postgres';
import pg from 'pg';
import { APP_CONFIG, type AppConfig } from '../config/app.config.js';
import { DATABASE_PING_TIMEOUT_MS } from './database.constants.js';
import * as schema from './schema/index.js';

export type DatabaseClient = NodePgDatabase<typeof schema>;
export type DatabaseHealthStatus = 'up' | 'not_configured' | 'down';

@Injectable()
export class DatabaseService implements OnModuleDestroy {
  private readonly pool: pg.Pool | null;
  private readonly client: DatabaseClient | null;

  constructor(@Inject(APP_CONFIG) config: AppConfig) {
    if (!config.databaseUrl) {
      this.pool = null;
      this.client = null;
      return;
    }

    this.pool = new pg.Pool({
      connectionString: config.databaseUrl,
      connectionTimeoutMillis: DATABASE_PING_TIMEOUT_MS,
    });
    this.client = drizzle(this.pool, { schema });
  }

  isConfigured(): boolean {
    return this.client !== null;
  }

  get db(): DatabaseClient {
    if (!this.client) {
      throw new Error(
        'Database is not configured. Set DATABASE_URL in your environment.',
      );
    }
    return this.client;
  }

  async ping(): Promise<DatabaseHealthStatus> {
    if (!this.pool) {
      return 'not_configured';
    }
    try {
      await this.pool.query('SELECT 1');
      return 'up';
    } catch {
      return 'down';
    }
  }

  async onModuleDestroy(): Promise<void> {
    if (this.pool) {
      await this.pool.end();
    }
  }
}
