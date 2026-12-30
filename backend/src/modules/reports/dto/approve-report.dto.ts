import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsDateString,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  MaxLength,
  Min,
} from 'class-validator';
import {
  REPORT_PRIORITIES,
  type ReportPriority,
} from '../../../database/schema/enums.js';

export class ApproveReportDto {
  @ApiProperty({ example: 1, description: 'ID đơn vị phụ trách' })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  assignedAgencyId: number;

  @ApiProperty({ enum: REPORT_PRIORITIES, example: 'HIGH' })
  @IsIn(REPORT_PRIORITIES)
  priority: ReportPriority;

  @ApiProperty({
    example: '2026-12-31T17:00:00.000Z',
    description: 'Hạn chót xử lý (ISO-8601)',
  })
  @IsDateString()
  dueDate: string;

  @ApiPropertyOptional({ example: 'Ưu tiên xử lý trước giờ cao điểm' })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  note?: string;
}
