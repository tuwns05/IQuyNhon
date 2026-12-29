import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsBoolean,
  IsInt,
  IsNumber,
  IsOptional,
  Max,
  Min,
} from 'class-validator';

export class ReverseGeoDto {
  @ApiProperty({ example: 13.779, description: 'Latitude in decimal degrees' })
  @Type(() => Number)
  @IsNumber()
  @Min(-90)
  @Max(90)
  lat!: number;

  @ApiProperty({
    example: 109.233,
    description: 'Longitude in decimal degrees',
  })
  @Type(() => Number)
  @IsNumber()
  @Min(-180)
  @Max(180)
  lng!: number;

  @ApiPropertyOptional({
    default: true,
    description: 'Check nearby active reports within radiusMeters',
  })
  @IsOptional()
  @IsBoolean()
  checkDuplicate?: boolean;

  @ApiPropertyOptional({
    default: 50,
    minimum: 10,
    maximum: 500,
    description: 'Duplicate search radius in meters',
  })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(10)
  @Max(500)
  radiusMeters?: number;
}
