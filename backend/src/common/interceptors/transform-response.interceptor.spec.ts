import { ExecutionContext } from '@nestjs/common';
import { firstValueFrom, of } from 'rxjs';
import { TransformResponseInterceptor } from './transform-response.interceptor.js';

describe('TransformResponseInterceptor', () => {
  const interceptor = new TransformResponseInterceptor();
  const context = {} as ExecutionContext;

  it('wraps plain return values in success envelope', async () => {
    const result = await firstValueFrom(
      interceptor.intercept(context, {
        handle: () => of({ status: 'ok', service: 'iquynhon-backend' }),
      }),
    );

    expect(result).toEqual({
      success: true,
      data: { status: 'ok', service: 'iquynhon-backend' },
      timestamp: expect.any(String),
    });
  });

  it('does not double-wrap already enveloped responses', async () => {
    const enveloped = {
      success: true,
      data: { id: 1 },
      timestamp: '2026-12-26T00:00:00.000Z',
    };

    const result = await firstValueFrom(
      interceptor.intercept(context, {
        handle: () => of(enveloped),
      }),
    );

    expect(result).toBe(enveloped);
  });
});
