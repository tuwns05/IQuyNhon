import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsOptional, IsString, MaxLength, MinLength } from 'class-validator';

export class LoginDto {
  @ApiProperty({ example: '0901234567 or citizen@iquynhon.vn' })
  @IsString()
  @MinLength(3)
  @MaxLength(255)
  identifier: string;

  @ApiProperty({ example: 'QuyNhon@123' })
  @IsString()
  @MinLength(1)
  @MaxLength(128)
  password: string;

  @ApiPropertyOptional({ example: 'iOS 18 / iPhone 15' })
  @IsOptional()
  @IsString()
  @MaxLength(255)
  deviceInfo?: string;
}
