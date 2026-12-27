import { ForbiddenException } from '@nestjs/common';
import type { AuthUser } from '../types/auth-user.interface.js';

export function assertAgencyScope(
  user: AuthUser,
  targetAgencyId: number,
): void {
  if (user.role === 'dispatcher') {
    return;
  }

  if (user.role === 'agency' && user.agencyId === targetAgencyId) {
    return;
  }

  throw new ForbiddenException(
    'You do not have permission to access resources for this agency',
  );
}
