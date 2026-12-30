import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsIn, IsOptional, IsString, MaxLength } from 'class-validator';
import {
  REJECT_CODES,
  type RejectCode,
} from '../../../database/schema/enums.js';

export class RejectReportDto {
  @ApiProperty({ enum: REJECT_CODES, example: 'DUPLICATE' })
  @IsIn(REJECT_CODES)
  rejectCode: RejectCode;

  @ApiPropertyOptional({
    example: 'Trùng với phản ánh #12 đã được tiếp nhận tại cùng vị trí',
  })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  rejectReason?: string;
}
