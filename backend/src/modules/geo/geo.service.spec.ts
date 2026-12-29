import { BadRequestException } from '@nestjs/common';
import { describe, expect, it, vi } from 'vitest';
import {
  haversineDistanceMeters,
  resolveWardFromLegacyName,
} from './data/quy-nhon-boundary.data.js';
import type { GeoRepository } from './geo.repository.js';
import { GeoService } from './geo.service.js';

function createGeoService(
  findNearbyActiveReports = vi.fn().mockResolvedValue([]),
) {
  const repo = {
    findNearbyActiveReports,
  } as unknown as GeoRepository;
  return { service: new GeoService(repo), findNearbyActiveReports };
}

describe('GeoService', () => {
  it('returns Quy Nhon boundary with all 6 merged wards', () => {
    const { service } = createGeoService();
    const boundary = service.getBoundary();

    expect(boundary.wards).toHaveLength(6);
    expect(boundary.wards.map((w) => w.name)).toEqual([
      'Quy Nhơn',
      'Quy Nhơn Nam',
      'Quy Nhơn Bắc',
      'Quy Nhơn Tây',
      'Quy Nhơn Đông',
      'Nhơn Châu',
    ]);
  });

  it('resolves all 6 wards accurately from coordinates', async () => {
    const { service } = createGeoService();

    const cases: Array<[number, number, string]> = [
      [13.779, 109.233, 'Quy Nhơn'],
      [13.751, 109.212, 'Quy Nhơn Nam'],
      [13.803, 109.185, 'Quy Nhơn Bắc'],
      [13.744, 109.152, 'Quy Nhơn Tây'],
      [13.848, 109.272, 'Quy Nhơn Đông'],
      [13.6215, 109.342, 'Nhơn Châu'],
    ];

    for (const [lat, lng, expectedWard] of cases) {
      const result = await service.reverseGeocode({
        lat,
        lng,
        checkDuplicate: false,
      });
      expect(result.isWithinQuyNhon).toBe(true);
      expect(result.wardName).toBe(expectedWard);
    }
  });

  it('rejects coordinates outside Quy Nhon with BadRequestException (400)', async () => {
    const { service } = createGeoService();

    await expect(
      service.reverseGeocode({ lat: 21.0285, lng: 105.8542 }), // Hanoi
    ).rejects.toThrow(BadRequestException);

    await expect(
      service.reverseGeocode({ lat: 10.7769, lng: 106.7009 }), // HCMC
    ).rejects.toThrow(BadRequestException);

    await expect(
      service.reverseGeocode({ lat: 13.65, lng: 109.28 }), // Open sea between mainland and Nhon Chau
    ).rejects.toThrow(BadRequestException);
  });

  it('returns nearby duplicates within 50m when checkDuplicate is enabled', async () => {
    const mockDuplicate = {
      id: 42,
      title: 'Ổ gà đường Nguyễn Tất Thành',
      status: 'IN_PROGRESS' as const,
      lat: 13.7791,
      lng: 109.2331,
      address: '12 Nguyễn Tất Thành',
      wardName: 'Quy Nhơn',
      distanceMeters: 15,
      createdAt: new Date(),
    };
    const findNearbyMock = vi.fn().mockResolvedValue([mockDuplicate]);
    const { service } = createGeoService(findNearbyMock);

    const result = await service.reverseGeocode({
      lat: 13.779,
      lng: 109.233,
    });

    expect(findNearbyMock).toHaveBeenCalledWith(13.779, 109.233, 50);
    expect(result.nearbyDuplicates).toEqual([mockDuplicate]);
  });

  it('maps legacy ward names to new merged ward names', () => {
    expect(resolveWardFromLegacyName('Phường Ghềnh Ráng')).toBe('Quy Nhơn Nam');
    expect(resolveWardFromLegacyName('Xã Nhơn Lý')).toBe('Quy Nhơn Đông');
    expect(resolveWardFromLegacyName('P. Hải Cảng')).toBe('Quy Nhơn');
    expect(resolveWardFromLegacyName('P. Bùi Thị Xuân')).toBe('Quy Nhơn Tây');
    expect(resolveWardFromLegacyName('P. Nhơn Phú')).toBe('Quy Nhơn Bắc');
    expect(resolveWardFromLegacyName('Xã Nhơn Châu')).toBe('Nhơn Châu');
    expect(resolveWardFromLegacyName('Phường Bến Nghé')).toBeNull();
  });

  it('calculates haversine distance accurately', () => {
    const distance = haversineDistanceMeters(13.779, 109.233, 13.7793, 109.233);
    expect(distance).toBeGreaterThan(30);
    expect(distance).toBeLessThan(36);
  });
});
