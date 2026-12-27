import bcrypt from 'bcryptjs';
import { AGENCY_CODES } from '../schema/enums.js';
import {
  DEFAULT_SEED_PASSWORD,
  SEED_AGENCIES,
  SEED_CATEGORIES,
  SEED_EMERGENCY_TYPES,
  SEED_USERS,
  buildSeedEmergencyTypeRecords,
  buildSeedUserRecords,
} from './seed-data.js';

describe('seed-data', () => {
  it('defines exactly 7 agencies matching spec codes', () => {
    expect(SEED_AGENCIES).toHaveLength(7);
    expect(SEED_AGENCIES.map((a) => a.code)).toEqual([...AGENCY_CODES]);
  });

  it('defines 7 categories with 6 mapped to urban agencies and "Vấn đề khác" null', () => {
    expect(SEED_CATEGORIES).toHaveLength(7);
    const otherCategory = SEED_CATEGORIES.find(
      (c) => c.name === 'Vấn đề khác',
    );
    expect(otherCategory).toBeDefined();
    expect(otherCategory?.defaultAgencyCode).toBeNull();

    const mapped = SEED_CATEGORIES.filter((c) => c.defaultAgencyCode !== null);
    expect(mapped).toHaveLength(6);
    const validUrbanCodes = AGENCY_CODES.filter((code) => code !== 'RESCUE');
    expect(
      mapped.map((c) => c.defaultAgencyCode).sort((a, b) => a.localeCompare(b)),
    ).toEqual([...validUrbanCodes].sort((a, b) => a.localeCompare(b)));
  });

  it('builds valid user records satisfying all database CHECK constraints', () => {
    const agencyIdByCode = new Map<string, number>(
      AGENCY_CODES.map((code, idx) => [code, idx + 1]),
    );
    const passwordHash = bcrypt.hashSync(DEFAULT_SEED_PASSWORD, 4);
    const records = buildSeedUserRecords(passwordHash, agencyIdByCode);

    expect(records).toHaveLength(SEED_USERS.length);
    for (const user of records) {
      expect(Boolean(user.phone || user.email)).toBe(true);
      if (user.role === 'agency') {
        expect(user.agencyId).not.toBeNull();
      }
      expect(bcrypt.compareSync(DEFAULT_SEED_PASSWORD, user.passwordHash)).toBe(
        true,
      );
    }
  });

  it('builds valid emergency_type records matching spec section 4.1', () => {
    const categoryIdByName = new Map<string, number>(
      SEED_CATEGORIES.map((category, idx) => [category.name, idx + 1]),
    );
    const records = buildSeedEmergencyTypeRecords(categoryIdByName);

    expect(records).toHaveLength(5);
    expect(SEED_EMERGENCY_TYPES.map((e) => e.code)).toEqual([
      'FALLEN_TREE',
      'OPEN_MANHOLE',
      'ROAD_SINKHOLE',
      'SEVERE_FLOOD_PIPE',
      'LIGHTING_ELECTRIC_LEAK',
    ]);
    for (const record of records) {
      expect(record.categoryId).toBeGreaterThan(0);
      expect(record.responseMinutes).toBeGreaterThan(0);
      expect(record.safetyTip?.trim().length).toBeGreaterThan(0);
    }
    const electricLeak = records.find(
      (r) => r.code === 'LIGHTING_ELECTRIC_LEAK',
    );
    expect(electricLeak?.responseMinutes).toBe(60);
    expect(electricLeak?.safetyTip).toContain('19001909');
  });
});
