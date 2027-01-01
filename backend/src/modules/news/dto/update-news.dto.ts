import { ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsOptional,
  IsString,
  MaxLength,
  MinLength,
} from 'class-validator';

export class UpdateNewsDto {
  @ApiPropertyOptional({ example: 'Tiêu đề cập nhật' })
  @IsOptional()
  @IsString()
  @MinLength(3)
  @MaxLength(255)
  title?: string;

  @ApiPropertyOptional({ example: 'Nội dung cập nhật...' })
  @IsOptional()
  @IsString()
  @MinLength(10)
  content?: string;

  @ApiPropertyOptional({ example: 'https://example.com/updated-image.jpg' })
  @IsOptional()
  @IsString()
  @MinLength(5)
  @MaxLength(1024)
  imageUrl?: string;
}
