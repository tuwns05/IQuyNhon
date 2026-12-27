import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsEmail,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  MaxLength,
  Min,
  MinLength,
} from 'class-validator';
import {
  QUY_NHON_WARDS,
  type QuyNhonWard,
} from '../../../common/constants/wards.constant.js';

const STAFF_ROLES = ['agency', 'dispatcher'] as const;
export type StaffRole = (typeof STAFF_ROLES)[number];

export class CreateUserDto {
  @ApiProperty({ example: 'Cán bộ Cây xanh' })
  @IsString()
  @MinLength(2)
  @MaxLength(255)
  fullName: string;

  @ApiPropertyOptional({ example: '0900000020' })
  @IsOptional()
  @IsString()
  @MaxLength(30)
  phone?: string;

  @ApiPropertyOptional({ example: 'greenery.staff@iquynhon.vn' })
  @IsOptional()
  @IsEmail()
  @MaxLength(255)
  email?: string;

  @ApiProperty({ minLength: 8 })
  @IsString()
  @MinLength(8)
  @MaxLength(128)
  password: string;

  @ApiProperty({ enum: STAFF_ROLES })
  @IsIn(STAFF_ROLES)
  role: StaffRole;

  @ApiPropertyOptional({ example: 5, nullable: true })
  @IsOptional()
  @IsInt()
  @Min(1)
  agencyId?: number | null;

  @ApiPropertyOptional({ enum: QUY_NHON_WARDS, nullable: true })
  @IsOptional()
  @IsIn(QUY_NHON_WARDS)
  managedWard?: QuyNhonWard | null;
}
