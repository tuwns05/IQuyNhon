import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsInt,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
} from 'class-validator';

export class UpdateTaskProgressDto {
  @ApiProperty({ minimum: 0, maximum: 100, example: 50 })
  @Type(() => Number)
  @IsInt()
  @Min(0)
  @Max(100)
  progressPercent: number;

  @ApiPropertyOptional({ example: 'Đã thu gom được khoảng 50% lượng rác.' })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  note?: string;
}
