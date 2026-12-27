import { ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsIn,
  IsOptional,
  IsString,
  MaxLength,
  MinLength,
  ValidateIf,
} from 'class-validator';
import {
  QUY_NHON_WARDS,
  type QuyNhonWard,
} from '../../../common/constants/wards.constant.js';

export class UpdateMyProfileDto {
  @ApiPropertyOptional({ example: 'Nguyễn Văn A' })
  @ValidateIf((_obj, value) => value !== undefined)
  @IsString()
  @MinLength(2)
  @MaxLength(255)
  fullName?: string;

  @ApiPropertyOptional({ enum: QUY_NHON_WARDS, nullable: true })
  @IsOptional()
  @IsIn(QUY_NHON_WARDS)
  homeWard?: QuyNhonWard | null;

  @ApiPropertyOptional({ nullable: true })
  @IsOptional()
  @IsString()
  @MaxLength(512)
  fcmToken?: string | null;
}
