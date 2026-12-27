import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsOptional, IsString, MaxLength, MinLength } from 'class-validator';

export class RefreshTokenDto {
  @ApiProperty()
  @IsString()
  @MinLength(20)
  @MaxLength(512)
  refreshToken: string;

  @ApiPropertyOptional({ example: 'Android 14 / Pixel 7' })
  @IsOptional()
  @IsString()
  @MaxLength(255)
  deviceInfo?: string;
}
