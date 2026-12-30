import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Post,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Public } from '../../common/decorators/public.decorator.js';
import { ReverseGeoDto } from './dto/reverse-geo.dto.js';
import {
  GeoService,
  type GeoBoundaryResponse,
  type ReverseGeoResponse,
} from './geo.service.js';

@ApiTags('Geo')
@Controller('geo')
export class GeoController {
  constructor(private readonly geoService: GeoService) {}

  @Public()
  @Get('boundary')
  @ApiOperation({
    summary: 'Get Quy Nhon map bounds, center, and 6 merged ward polygons',
  })
  getBoundary(): GeoBoundaryResponse {
    return this.geoService.getBoundary();
  }

  @ApiBearerAuth()
  @Post('reverse')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary:
      'Validate coordinates inside Quy Nhon, resolve ward, and detect nearby duplicates within 50m',
  })
  reverse(@Body() dto: ReverseGeoDto): Promise<ReverseGeoResponse> {
    return this.geoService.reverseGeocode(dto);
  }
}
