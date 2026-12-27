import { ApiPropertyOptional } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import {
  IsBoolean,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  MaxLength,
  Min,
  MinLength,
  ValidateIf,
} from 'class-validator';
import {
  QUY_NHON_WARDS,
  type QuyNhonWard,
} from '../../../common/constants/wards.constant.js';
import { USER_ROLES, type UserRole } from '../../../database/schema/enums.js';

export class UpdateUserDto {
  @ApiPropertyOptional({ example: 'Cán bộ Môi trường 1' })
  @ValidateIf((_obj, value) => value !== undefined)
  @IsString()
  @MinLength(2)
  @MaxLength(255)
  fullName?: string;

  @ApiPropertyOptional({ enum: USER_ROLES })
  @ValidateIf((_obj, value) => value !== undefined)
  @IsIn(USER_ROLES)
  role?: UserRole;

  @ApiPropertyOptional({ nullable: true })
  @IsOptional()
  @IsInt()
  @Min(1)
  agencyId?: number | null;

  @ApiPropertyOptional({ enum: QUY_NHON_WARDS, nullable: true })
  @IsOptional()
  @IsIn(QUY_NHON_WARDS)
  managedWard?: QuyNhonWard | null;

  @ApiPropertyOptional({ enum: QUY_NHON_WARDS, nullable: true })
  @IsOptional()
  @IsIn(QUY_NHON_WARDS)
  homeWard?: QuyNhonWard | null;

  @ApiPropertyOptional()
  @Transform(({ obj, key }) => (obj as Record<string, unknown>)[key])
  @ValidateIf((_obj, value) => value !== undefined)
  @IsBoolean()
  isActive?: boolean;
}
