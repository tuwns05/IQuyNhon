import { BadRequestException, Injectable } from '@nestjs/common';
import type { QuyNhonWard } from '../../common/constants/wards.constant.js';
import {
  QUY_NHON_BOUNDS,
  QUY_NHON_CENTER,
  QUY_NHON_WARD_BOUNDARIES,
  resolveQuyNhonWard,
  type GeoBounds,
  type GeoPoint,
  type WardBoundaryDefinition,
} from './data/quy-nhon-boundary.data.js';
import type { ReverseGeoDto } from './dto/reverse-geo.dto.js';
import { GeoRepository, type NearbyDuplicateReport } from './geo.repository.js';

export interface GeoBoundaryResponse {
  center: GeoPoint;
  bounds: GeoBounds;
  wards: readonly WardBoundaryDefinition[];
}

export interface ReverseGeoResponse {
  isWithinQuyNhon: true;
  lat: number;
  lng: number;
  wardName: QuyNhonWard;
  legacyWards: readonly string[];
  formattedArea: string;
  duplicateRadiusMeters: number;
  nearbyDuplicates: NearbyDuplicateReport[];
}

@Injectable()
export class GeoService {
  constructor(private readonly geoRepository: GeoRepository) {}

  getBoundary(): GeoBoundaryResponse {
    return {
      center: QUY_NHON_CENTER,
      bounds: QUY_NHON_BOUNDS,
      wards: QUY_NHON_WARD_BOUNDARIES,
    };
  }

  async reverseGeocode(dto: ReverseGeoDto): Promise<ReverseGeoResponse> {
    const ward = resolveQuyNhonWard(dto.lat, dto.lng);
    if (!ward) {
      throw new BadRequestException(
        'Tọa độ nằm ngoài khu vực Quy Nhơn. Hệ thống chỉ tiếp nhận phản ánh trong địa bàn Quy Nhơn.',
      );
    }

    const radiusMeters = dto.radiusMeters ?? 50;
    const nearbyDuplicates =
      (dto.checkDuplicate ?? true)
        ? await this.geoRepository.findNearbyActiveReports(
            dto.lat,
            dto.lng,
            radiusMeters,
          )
        : [];
    const prefix = ward.name === 'Nhơn Châu' ? 'Xã' : 'Phường';

    return {
      isWithinQuyNhon: true,
      lat: dto.lat,
      lng: dto.lng,
      wardName: ward.name,
      legacyWards: ward.legacyWards,
      formattedArea: `${prefix} ${ward.name}, Khu vực Quy Nhơn`,
      duplicateRadiusMeters: radiusMeters,
      nearbyDuplicates,
    };
  }
}
