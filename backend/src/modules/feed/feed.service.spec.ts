import { BadRequestException } from '@nestjs/common';
import { describe, expect, it, vi } from 'vitest';
import type { AuthUser } from '../../common/types/auth-user.interface.js';
import type { FeedRepository } from './feed.repository.js';
import {
  FeedService,
  PUBLIC_FEED_STATUSES,
  resolveVisibleStatuses,
} from './feed.service.js';

const CITIZEN: AuthUser = {
  id: 10,
  role: 'citizen',
  agencyId: null,
  managedWard: null,
};

const DISPATCHER: AuthUser = {
  id: 1,
  role: 'dispatcher',
  agencyId: null,
  managedWard: 'Quy Nhơn',
};

function createFeedService() {
  const findFeedReports = vi.fn().mockResolvedValue({
    items: [],
    total: 0,
    statusCounts: {},
  });
  const findMapMarkers = vi.fn().mockResolvedValue({
    items: [],
    totalInBounds: 0,
    truncated: false,
  });
  const repo = {
    findFeedReports,
    findMapMarkers,
  } as unknown as FeedRepository;
  return { service: new FeedService(repo), findFeedReports, findMapMarkers };
}

describe('FeedService & visibility policy', () => {
  it('hides PENDING, REJECTED, CANCELLED from citizens', () => {
    const defaultStatuses = resolveVisibleStatuses('citizen');
    expect(defaultStatuses).toEqual([...PUBLIC_FEED_STATUSES]);
    expect(defaultStatuses).not.toContain('PENDING');
    expect(defaultStatuses).not.toContain('REJECTED');
    expect(defaultStatuses).not.toContain('CANCELLED');

    expect(resolveVisibleStatuses('citizen', 'PENDING')).toEqual([]);
    expect(resolveVisibleStatuses('citizen', 'REJECTED')).toEqual([]);
    expect(resolveVisibleStatuses('citizen', 'IN_PROGRESS')).toEqual([
      'IN_PROGRESS',
    ]);
  });

  it('allows dispatcher to inspect PENDING and all statuses', () => {
    expect(resolveVisibleStatuses('dispatcher')).toContain('PENDING');
    expect(resolveVisibleStatuses('dispatcher', 'PENDING')).toEqual([
      'PENDING',
    ]);
  });

  it('returns empty map markers without querying repo when citizen filters by PENDING', async () => {
    const { service, findMapMarkers } = createFeedService();
    const res = await service.listMapMarkers(CITIZEN, {
      minLat: 13.7,
      minLng: 109.15,
      maxLat: 13.85,
      maxLng: 109.3,
      status: 'PENDING',
    });

    expect(res).toEqual({ items: [], totalInBounds: 0, truncated: false });
    expect(findMapMarkers).not.toHaveBeenCalled();
  });

  it('queries map markers for dispatcher requesting PENDING', async () => {
    const { service, findMapMarkers } = createFeedService();
    await service.listMapMarkers(DISPATCHER, {
      minLat: 13.7,
      minLng: 109.15,
      maxLat: 13.85,
      maxLng: 109.3,
      status: 'PENDING',
    });

    expect(findMapMarkers).toHaveBeenCalledWith(
      expect.objectContaining({
        visibleStatuses: ['PENDING'],
        minLat: 13.7,
        maxLat: 13.85,
      }),
    );
  });

  it('rejects invalid bbox (min >= max) with BadRequestException', async () => {
    const { service } = createFeedService();

    await expect(
      service.listMapMarkers(CITIZEN, {
        minLat: 13.85,
        minLng: 109.15,
        maxLat: 13.7,
        maxLng: 109.3,
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('passes public statuses to repository for citizen feed listing', async () => {
    const { service, findFeedReports } = createFeedService();
    await service.listReports(CITIZEN, { page: 1, limit: 10 });

    expect(findFeedReports).toHaveBeenCalledWith(
      expect.objectContaining({
        userId: CITIZEN.id,
        visibleStatuses: [...PUBLIC_FEED_STATUSES],
        excludeUnverifiedUrgent: true,
      }),
    );
  });

  it('excludes unverified urgent reports for citizen and includes them for dispatcher in listReports', async () => {
    const { service, findFeedReports } = createFeedService();

    await service.listReports(CITIZEN, { page: 1, limit: 10 });
    expect(findFeedReports).toHaveBeenLastCalledWith(
      expect.objectContaining({
        excludeUnverifiedUrgent: true,
      }),
    );

    await service.listReports(DISPATCHER, { page: 1, limit: 10 });
    expect(findFeedReports).toHaveBeenLastCalledWith(
      expect.objectContaining({
        excludeUnverifiedUrgent: false,
      }),
    );
  });

  it('excludes unverified urgent reports for citizen and includes them for dispatcher in listMapMarkers', async () => {
    const { service, findMapMarkers } = createFeedService();

    await service.listMapMarkers(CITIZEN, {
      minLat: 13.7,
      minLng: 109.15,
      maxLat: 13.85,
      maxLng: 109.3,
    });
    expect(findMapMarkers).toHaveBeenLastCalledWith(
      expect.objectContaining({
        excludeUnverifiedUrgent: true,
      }),
    );

    await service.listMapMarkers(DISPATCHER, {
      minLat: 13.7,
      minLng: 109.15,
      maxLat: 13.85,
      maxLng: 109.3,
    });
    expect(findMapMarkers).toHaveBeenLastCalledWith(
      expect.objectContaining({
        excludeUnverifiedUrgent: false,
      }),
    );
  });
});
