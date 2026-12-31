import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  ArrayMaxSize,
  IsArray,
  IsNotEmpty,
  IsOptional,
  IsString,
  MaxLength,
} from 'class-validator';

export class ReopenReportDto {
  @ApiProperty({ example: 'Rác thải vẫn còn tồn đọng ngay góc đường.' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(500)
  reopenReason: string;

  @ApiPropertyOptional({
    type: [String],
    example: ['https://cdn.example.com/reports/reopen-1.jpg'],
  })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(10)
  @IsString({ each: true })
  @IsNotEmpty({ each: true })
  reopenImages?: string[];
}
