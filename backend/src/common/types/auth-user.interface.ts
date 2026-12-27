import type { UserRole } from '../../database/schema/enums.js';

export interface AuthUser {
  id: number;
  role: UserRole;
  agencyId: number | null;
  managedWard: string | null;
}
