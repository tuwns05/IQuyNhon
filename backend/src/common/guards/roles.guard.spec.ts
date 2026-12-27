import { ExecutionContext, ForbiddenException } from '@nestjs/common';
import type { Reflector } from '@nestjs/core';
import type { AuthUser } from '../types/auth-user.interface.js';
import { RolesGuard } from './roles.guard.js';

function createContext(user?: AuthUser) {
  return {
    getHandler: () => () => undefined,
    getClass: () => class TestController {},
    switchToHttp: () => ({
      getRequest: () => ({ user }),
    }),
  } as unknown as ExecutionContext;
}

describe('RolesGuard', () => {
  const reflectorMock = {
    getAllAndOverride: vi.fn(),
  };
  const guard = new RolesGuard(reflectorMock as unknown as Reflector);

  beforeEach(() => {
    vi.clearAllMocks();
  });

  it('allows access when no roles metadata is declared', () => {
    reflectorMock.getAllAndOverride.mockReturnValue(undefined);
    expect(guard.canActivate(createContext())).toBe(true);
  });

  it('allows access when user role matches required roles', () => {
    reflectorMock.getAllAndOverride.mockReturnValue(['dispatcher', 'agency']);
    const user: AuthUser = {
      id: 1,
      role: 'dispatcher',
      agencyId: null,
      managedWard: null,
    };
    expect(guard.canActivate(createContext(user))).toBe(true);
  });

  it('throws ForbiddenException when user role is not allowed', () => {
    reflectorMock.getAllAndOverride.mockReturnValue(['dispatcher']);
    const user: AuthUser = {
      id: 2,
      role: 'citizen',
      agencyId: null,
      managedWard: null,
    };
    expect(() => guard.canActivate(createContext(user))).toThrow(
      ForbiddenException,
    );
  });
});
