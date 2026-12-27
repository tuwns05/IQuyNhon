import {
  ArgumentsHost,
  BadRequestException,
  NotFoundException,
} from '@nestjs/common';
import { AllExceptionsFilter } from './http-exception.filter.js';

function createMockHost(path = '/api/test') {
  const status = vi.fn().mockReturnThis();
  const json = vi.fn();
  const response = { status, json };
  const request = { url: path };

  const host = {
    switchToHttp: () => ({
      getResponse: () => response,
      getRequest: () => request,
    }),
  } as unknown as ArgumentsHost;

  return { host, status, json };
}

describe('AllExceptionsFilter', () => {
  const filter = new AllExceptionsFilter();

  it('formats BadRequestException with string message', () => {
    const { host, status, json } = createMockHost('/api/reports');

    filter.catch(new BadRequestException('Invalid payload'), host);

    expect(status).toHaveBeenCalledWith(400);
    expect(json).toHaveBeenCalledWith(
      expect.objectContaining({
        success: false,
        statusCode: 400,
        message: 'Invalid payload',
        path: '/api/reports',
        timestamp: expect.any(String),
      }),
    );
  });

  it('formats ValidationPipe BadRequestException with error array', () => {
    const { host, status, json } = createMockHost('/api/reports');

    filter.catch(
      new BadRequestException(['title should not be empty', 'lat must be a number']),
      host,
    );

    expect(status).toHaveBeenCalledWith(400);
    expect(json).toHaveBeenCalledWith(
      expect.objectContaining({
        success: false,
        statusCode: 400,
        message: 'Validation failed',
        errors: ['title should not be empty', 'lat must be a number'],
        path: '/api/reports',
        timestamp: expect.any(String),
      }),
    );
  });

  it('formats NotFoundException with 404 status', () => {
    const { host, status, json } = createMockHost('/api/reports/999');

    filter.catch(new NotFoundException('Report not found'), host);

    expect(status).toHaveBeenCalledWith(404);
    expect(json).toHaveBeenCalledWith(
      expect.objectContaining({
        success: false,
        statusCode: 404,
        message: 'Report not found',
        path: '/api/reports/999',
        timestamp: expect.any(String),
      }),
    );
  });

  it('formats unknown errors as 500 without leaking details', () => {
    const { host, status, json } = createMockHost('/api/boom');

    filter.catch(new Error('sensitive database password leaked'), host);

    expect(status).toHaveBeenCalledWith(500);
    const payload = json.mock.calls[0]?.[0] as Record<string, unknown>;
    expect(payload).toMatchObject({
      success: false,
      statusCode: 500,
      message: 'Internal server error',
      path: '/api/boom',
    });
    expect(JSON.stringify(payload)).not.toContain('sensitive');
    expect(JSON.stringify(payload)).not.toContain('stack');
  });
});
