import { ExecutionContext, UnauthorizedException } from '@nestjs/common';
import type { Reflector } from '@nestjs/core';
import type { TokenService } from '../../modules/auth/token.service.js';
import { JwtAuthGuard } from './jwt-auth.guard.js';

function createContext(authorization?: string) {
  const request: {
    headers: Record<string, string | undefined>;
    user?: unknown;
  } = {
    headers: authorization ? { authorization } : {},
  };
  const context = {
    getHandler: () => () => undefined,
    getClass: () => class TestController {},
    switchToHttp: () => ({
      getRequest: () => request,
    }),
  } as unknown as ExecutionContext;
  return { context, request };
}

describe('JwtAuthGuard', () => {
  const reflectorMock = {
    getAllAndOverride: vi.fn(),
  };
  const tokenServiceMock = {
    verifyAccessToken: vi.fn(),
  };

  const guard = new JwtAuthGuard(
    reflectorMock as unknown as Reflector,
    tokenServiceMock as unknown as TokenService,
  );

  beforeEach(() => {
    vi.clearAllMocks();
  });

  it('allows requests on @Public() routes without Authorization header', async () => {
    reflectorMock.getAllAndOverride.mockReturnValue(true);
    const { context } = createContext();

    await expect(guard.canActivate(context)).resolves.toBe(true);
    expect(tokenServiceMock.verifyAccessToken).not.toHaveBeenCalled();
  });

  it('throws UnauthorizedException when Authorization header is missing', async () => {
    reflectorMock.getAllAndOverride.mockReturnValue(false);
    const { context } = createContext();

    await expect(guard.canActivate(context)).rejects.toThrow(
      UnauthorizedException,
    );
  });

  it('throws UnauthorizedException when header scheme is not Bearer', async () => {
    reflectorMock.getAllAndOverride.mockReturnValue(false);
    const { context } = createContext('Basic abc123');

    await expect(guard.canActivate(context)).rejects.toThrow(
      UnauthorizedException,
    );
  });

  it('attaches verified AuthUser to request.user', async () => {
    reflectorMock.getAllAndOverride.mockReturnValue(false);
    const authUser = {
      id: 7,
      role: 'agency' as const,
      agencyId: 2,
      managedWard: 'Quy Nhơn',
    };
    tokenServiceMock.verifyAccessToken.mockResolvedValue(authUser);
    const { context, request } = createContext('Bearer valid.jwt.token');

    await expect(guard.canActivate(context)).resolves.toBe(true);
    expect(tokenServiceMock.verifyAccessToken).toHaveBeenCalledWith(
      'valid.jwt.token',
    );
    expect(request.user).toEqual(authUser);
  });
});
