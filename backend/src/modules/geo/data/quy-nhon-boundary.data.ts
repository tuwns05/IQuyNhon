import type { QuyNhonWard } from '../../../common/constants/wards.constant.js';

export interface GeoPoint {
  lat: number;
  lng: number;
}

export interface GeoBounds {
  southwest: GeoPoint;
  northeast: GeoPoint;
}

export interface WardBoundaryDefinition {
  name: QuyNhonWard;
  legacyWards: readonly string[];
  center: GeoPoint;
  polygon: readonly GeoPoint[];
}

const ring = (pts: readonly [number, number][]): readonly GeoPoint[] =>
  pts.map(([lat, lng]) => ({ lat, lng }));

export const QUY_NHON_CENTER: GeoPoint = { lat: 13.782, lng: 109.2197 };

export const QUY_NHON_BOUNDS: GeoBounds = {
  southwest: { lat: 13.6, lng: 109.11 },
  northeast: { lat: 13.945, lng: 109.365 },
};

/** 6 đơn vị hành chính khu vực Quy Nhơn sau sáp nhập. */
export const QUY_NHON_WARD_BOUNDARIES: readonly WardBoundaryDefinition[] = [
  {
    name: 'Quy Nhơn',
    legacyWards: ['Hải Cảng', 'Thị Nại', 'Trần Phú', 'Đống Đa'],
    center: { lat: 13.779, lng: 109.233 },
    polygon: ring([
      [13.765, 109.218],
      [13.765, 109.252],
      [13.792, 109.252],
      [13.802, 109.236],
      [13.798, 109.212],
      [13.776, 109.212],
    ]),
  },
  {
    name: 'Quy Nhơn Nam',
    legacyWards: ['Ngô Mây', 'Nguyễn Văn Cừ', 'Quang Trung', 'Ghềnh Ráng'],
    center: { lat: 13.751, lng: 109.212 },
    polygon: ring([
      [13.695, 109.185],
      [13.695, 109.238],
      [13.765, 109.238],
      [13.765, 109.218],
      [13.776, 109.212],
      [13.776, 109.185],
    ]),
  },
  {
    name: 'Quy Nhơn Bắc',
    legacyWards: ['Trần Quang Diệu', 'Nhơn Phú'],
    center: { lat: 13.803, lng: 109.185 },
    polygon: ring([
      [13.776, 109.155],
      [13.776, 109.212],
      [13.798, 109.212],
      [13.845, 109.212],
      [13.845, 109.155],
    ]),
  },
  {
    name: 'Quy Nhơn Tây',
    legacyWards: ['Bùi Thị Xuân', 'Phước Mỹ'],
    center: { lat: 13.744, lng: 109.152 },
    polygon: ring([
      [13.685, 109.112],
      [13.685, 109.185],
      [13.776, 109.185],
      [13.776, 109.155],
      [13.79, 109.155],
      [13.79, 109.112],
    ]),
  },
  {
    name: 'Quy Nhơn Đông',
    legacyWards: ['Nhơn Hội', 'Nhơn Lý', 'Nhơn Hải', 'Nhơn Bình'],
    center: { lat: 13.848, lng: 109.272 },
    polygon: ring([
      [13.765, 109.252],
      [13.765, 109.338],
      [13.94, 109.338],
      [13.94, 109.212],
      [13.802, 109.212],
      [13.802, 109.236],
      [13.792, 109.252],
    ]),
  },
  {
    name: 'Nhơn Châu',
    legacyWards: ['Nhơn Châu'],
    center: { lat: 13.6215, lng: 109.342 },
    polygon: ring([
      [13.605, 109.325],
      [13.605, 109.36],
      [13.642, 109.36],
      [13.642, 109.325],
    ]),
  },
];

function isPointInPolygon(
  lat: number,
  lng: number,
  polygon: readonly GeoPoint[],
): boolean {
  let inside = false;
  for (let i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    const { lng: xi, lat: yi } = polygon[i];
    const { lng: xj, lat: yj } = polygon[j];

    const onEdge =
      Math.abs((xj - xi) * (lat - yi) - (yj - yi) * (lng - xi)) < 1e-10 &&
      lng >= Math.min(xi, xj) - 1e-10 &&
      lng <= Math.max(xi, xj) + 1e-10 &&
      lat >= Math.min(yi, yj) - 1e-10 &&
      lat <= Math.max(yi, yj) + 1e-10;
    if (onEdge) return true;

    if (
      yi > lat !== yj > lat &&
      lng < ((xj - xi) * (lat - yi)) / (yj - yi) + xi
    ) {
      inside = !inside;
    }
  }
  return inside;
}

export function resolveQuyNhonWard(
  lat: number,
  lng: number,
): WardBoundaryDefinition | null {
  const { southwest, northeast } = QUY_NHON_BOUNDS;
  if (
    lat < southwest.lat ||
    lat > northeast.lat ||
    lng < southwest.lng ||
    lng > northeast.lng
  ) {
    return null;
  }
  return (
    QUY_NHON_WARD_BOUNDARIES.find((w) =>
      isPointInPolygon(lat, lng, w.polygon),
    ) ?? null
  );
}

export function resolveWardFromLegacyName(rawName: string): QuyNhonWard | null {
  const normalized = rawName
    .trim()
    .toLowerCase()
    .replace(/^(phường|xã|p\.|x\.)\s*/i, '')
    .trim();
  if (!normalized) return null;
  const match = QUY_NHON_WARD_BOUNDARIES.find(
    (w) =>
      w.name.toLowerCase() === normalized ||
      w.legacyWards.some((l) => l.toLowerCase() === normalized),
  );
  return match?.name ?? null;
}

export function haversineDistanceMeters(
  lat1: number,
  lng1: number,
  lat2: number,
  lng2: number,
): number {
  const rad = (deg: number) => (deg * Math.PI) / 180;
  const a =
    Math.sin(rad(lat2 - lat1) / 2) ** 2 +
    Math.cos(rad(lat1)) *
      Math.cos(rad(lat2)) *
      Math.sin(rad(lng2 - lng1) / 2) ** 2;
  return 6_371_000 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}
