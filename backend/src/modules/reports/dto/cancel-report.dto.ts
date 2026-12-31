import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsOptional, IsString, MaxLength } from 'class-validator';

export class CancelReportDto {
  @ApiPropertyOptional({ example: 'Tôi đã gửi nhầm thông tin địa điểm.' })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  note?: string;
}
