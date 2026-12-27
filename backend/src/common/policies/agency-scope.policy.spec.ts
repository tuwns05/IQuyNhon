import { ForbiddenException } from '@nestjs/common';
import type { AuthUser } from '../types/auth-user.interface.js';
import { assertAgencyScope } from './agency-scope.policy.js';

describe('assertAgencyScope', () => {
  const dispatcher: AuthUser = {
    id: 1,
    role: 'dispatcher',
    agencyId: null,
    managedWard: 'Quy Nhơn',
  };
  const envStaff: AuthUser = {
    id: 2,
    role: 'agency',
    agencyId: 10,
    managedWard: 'Quy Nhơn',
  };
  const citizen: AuthUser = {
    id: 3,
    role: 'citizen',
    agencyId: null,
    managedWard: null,
  };

  it('allows dispatcher for any agency id', () => {
    expect(() => assertAgencyScope(dispatcher, 10)).not.toThrow();
    expect(() => assertAgencyScope(dispatcher, 99)).not.toThrow();
  });

  it('allows agency staff when agencyId matches', () => {
    expect(() => assertAgencyScope(envStaff, 10)).not.toThrow();
  });

  it('throws ForbiddenException when agency staff targets another agency', () => {
    expect(() => assertAgencyScope(envStaff, 20)).toThrow(ForbiddenException);
  });

  it('throws ForbiddenException for citizen role', () => {
    expect(() => assertAgencyScope(citizen, 10)).toThrow(ForbiddenException);
  });
});
