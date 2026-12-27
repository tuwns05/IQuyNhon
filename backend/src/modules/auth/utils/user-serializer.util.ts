import type { UserRole } from '../../../database/schema/enums.js';
import type { UserRow } from '../../../database/schema/users.schema.js';

export interface AgencySummary {
  id: number;
  code: string;
  name: string;
}

export interface UserPublicProfile {
  id: number;
  fullName: string;
  phone: string | null;
  email: string | null;
  role: UserRole;
  agencyId: number | null;
  agency?: AgencySummary | null;
  managedWard: string | null;
  homeWard: string | null;
  phoneVerifiedAt: Date | null;
  urgentBlockedUntil: Date | null;
  isActive: boolean;
  fcmToken: string | null;
  createdAt: Date;
}

export function toUserPublicProfile(
  row: UserRow,
  agency?: AgencySummary | null,
): UserPublicProfile {
  const profile: UserPublicProfile = {
    id: row.id,
    fullName: row.fullName,
    phone: row.phone,
    email: row.email,
    role: row.role,
    agencyId: row.agencyId,
    managedWard: row.managedWard,
    homeWard: row.homeWard,
    phoneVerifiedAt: row.phoneVerifiedAt,
    urgentBlockedUntil: row.urgentBlockedUntil,
    isActive: row.isActive,
    fcmToken: row.fcmToken,
    createdAt: row.createdAt,
  };

  if (agency !== undefined) {
    profile.agency = agency;
  }

  return profile;
}
