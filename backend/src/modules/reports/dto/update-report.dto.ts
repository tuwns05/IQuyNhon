import { ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  IsArray,
  IsBoolean,
  IsInt,
  IsNotEmpty,
  IsNumber,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
  ValidateIf,
} from 'class-validator';

export class UpdateReportDto {
  @ApiPropertyOptional({ example: 'Rác thải tồn đọng (đã cập nhật vị trí)' })
  @ValidateIf((_o: unknown, v: unknown) => v !== undefined)
  @IsString()
  @IsNotEmpty()
  @MaxLength(255)
  title?: string;

  @ApiPropertyOptional({
    example: 'Cập nhật thêm mô tả chi tiết về hiện trường.',
  })
  @ValidateIf((_o: unknown, v: unknown) => v !== undefined)
  @IsString()
  @IsNotEmpty()
  description?: string;

  @ApiPropertyOptional({ example: 13.7768 })
  @ValidateIf((_o: unknown, v: unknown) => v !== undefined)
  @Type(() => Number)
  @IsNumber()
  @Min(-90)
  @Max(90)
  lat?: number;

  @ApiPropertyOptional({ example: 109.2236 })
  @ValidateIf((_o: unknown, v: unknown) => v !== undefined)
  @Type(() => Number)
  @IsNumber()
  @Min(-180)
  @Max(180)
  lng?: number;

  @ApiPropertyOptional({ example: '12 Nguyễn Huệ, Quy Nhơn' })
  @ValidateIf((_o: unknown, v: unknown) => v !== undefined)
  @IsString()
  @IsNotEmpty()
  @MaxLength(500)
  address?: string;

  @ApiPropertyOptional({ example: 1 })
  @ValidateIf((_o: unknown, v: unknown) => v !== undefined)
  @Type(() => Number)
  @IsInt()
  @Min(1)
  categoryId?: number;

  @ApiPropertyOptional({
    type: [String],
    example: ['https://cdn.example.com/reports/before-updated.jpg'],
  })
  @ValidateIf((_o: unknown, v: unknown) => v !== undefined)
  @IsArray()
  @ArrayMaxSize(10)
  @IsString({ each: true })
  @IsNotEmpty({ each: true })
  beforeImages?: string[];

  @ApiPropertyOptional({
    example: 'https://cdn.example.com/reports/thumb-updated.jpg',
    nullable: true,
  })
  @IsOptional()
  @IsString()
  @MaxLength(1024)
  thumbnailUrl?: string | null;

  @ApiPropertyOptional({ example: true })
  @ValidateIf((_o: unknown, v: unknown) => v !== undefined)
  @IsBoolean()
  isAnonymous?: boolean;
}
