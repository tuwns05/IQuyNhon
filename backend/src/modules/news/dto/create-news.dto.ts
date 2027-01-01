import { ApiProperty } from '@nestjs/swagger';
import { IsString, MaxLength, MinLength } from 'class-validator';

export class CreateNewsDto {
  @ApiProperty({ example: 'Khai mạc chuỗi hoạt động lễ hội biển Quy Nhơn' })
  @IsString()
  @MinLength(3)
  @MaxLength(255)
  title: string;

  @ApiProperty({ example: 'Nội dung chi tiết bài tin tức...' })
  @IsString()
  @MinLength(10)
  content: string;

  @ApiProperty({ example: 'https://example.com/news-image.jpg' })
  @IsString()
  @MinLength(5)
  @MaxLength(1024)
  imageUrl: string;
}
