import { Test, TestingModule } from '@nestjs/testing';
import { AppController } from './app.controller.js';
import { AppService } from './app.service.js';
import { DatabaseService } from './database/database.service.js';

describe('AppController', () => {
  let appController: AppController;
  const mockDatabaseService = {
    ping: vi.fn().mockResolvedValue('not_configured'),
  };

  beforeEach(async () => {
    vi.clearAllMocks();
    const app: TestingModule = await Test.createTestingModule({
      controllers: [AppController],
      providers: [
        AppService,
        { provide: DatabaseService, useValue: mockDatabaseService },
      ],
    }).compile();

    appController = app.get<AppController>(AppController);
  });

  describe('root', () => {
    it('returns service info', () => {
      expect(appController.getInfo()).toEqual({
        status: 'ok',
        service: 'iquynhon-backend',
      });
    });

    it('returns health check with database status', async () => {
      await expect(appController.getHealth()).resolves.toEqual({
        status: 'ok',
        database: 'not_configured',
      });
      expect(mockDatabaseService.ping).toHaveBeenCalledTimes(1);
    });
  });
});
