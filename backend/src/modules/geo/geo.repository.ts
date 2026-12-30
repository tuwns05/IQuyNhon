import { Injectable } from '@nestjs/common';
import { and, between, notInArray } from 'drizzle-orm';
import { DatabaseService } from '../../database/database.service.js';
import {
  reports,
  type ReportStatusValue,
} from '../../database/schema/index.js';
import { haversineDistanceMeters } from './data/quy-nhon-boundary.data.js';

export interface NearbyDuplicateReport {
  id: number;
  title: string;
  status: ReportStatusValue;
  lat: number;
  lng: number;
  address: string;
  wardName: string | null;
  distanceMeters: number;
  createdAt: Date;
}

const EXCLUDED_DUPLICATE_STATUSES: ReportStatusValue[] = [
  'REJECTED',
  'CANCELLED',
  'CLOSED',
];

@Injectable()
export class GeoRepository {
  constructor(private readonly databaseService: DatabaseService) {}

  async findNearbyActiveReports(
    lat: number,
    lng: number,
    radiusMeters: number,
    limit = 10,
  ): Promise<NearbyDuplicateReport[]> {
    const latDelta = radiusMeters / 111_320;
    const cosLat = Math.max(Math.cos((lat * Math.PI) / 180), 0.01);
    const lngDelta = radiusMeters / (111_320 * cosLat);

    const candidates = await this.databaseService.db
      .select({
        id: reports.id,
        title: reports.title,
        status: reports.status,
        lat: reports.lat,
        lng: reports.lng,
        address: reports.address,
        wardName: reports.wardName,
        createdAt: reports.createdAt,
      })
      .from(reports)
      .where(
        and(
          between(reports.lat, lat - latDelta, lat + latDelta),
          between(reports.lng, lng - lngDelta, lng + lngDelta),
          notInArray(reports.status, EXCLUDED_DUPLICATE_STATUSES),
        ),
      );

    return candidates
      .map((row) => ({
        ...row,
        distanceMeters: Math.round(
          haversineDistanceMeters(lat, lng, row.lat, row.lng),
        ),
      }))
      .filter((row) => row.distanceMeters <= radiusMeters)
      .sort((a, b) => a.distanceMeters - b.distanceMeters)
      .slice(0, limit);
  }
}
