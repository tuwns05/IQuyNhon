import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsEmail,
  IsIn,
  IsOptional,
  IsString,
  MaxLength,
  MinLength,
} from 'class-validator';
import {
  QUY_NHON_WARDS,
  type QuyNhonWard,
} from '../../../common/constants/wards.constant.js';

export class RegisterDto {
  @ApiProperty({ example: 'Nguyễn Văn A' })
  @IsString()
  @MinLength(2)
  @MaxLength(255)
  fullName: string;

  @ApiPropertyOptional({ example: '0901234567' })
  @IsOptional()
  @IsString()
  @MaxLength(30)
  phone?: string;

  @ApiPropertyOptional({ example: 'nguyenvana@gmail.com' })
  @IsOptional()
  @IsEmail()
  @MaxLength(255)
  email?: string;

  @ApiProperty({ example: 'MatKhau@123', minLength: 8 })
  @IsString()
  @MinLength(8)
  @MaxLength(128)
  password: string;

  @ApiPropertyOptional({ enum: QUY_NHON_WARDS, nullable: true })
  @IsOptional()
  @IsIn(QUY_NHON_WARDS)
  homeWard?: QuyNhonWard | null;

  @ApiPropertyOptional({ example: 'Android 14 / Pixel 7' })
  @IsOptional()
  @IsString()
  @MaxLength(255)
  deviceInfo?: string;
}
