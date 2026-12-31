import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  ArrayMinSize,
  IsArray,
  IsNotEmpty,
  IsOptional,
  IsString,
  MaxLength,
} from 'class-validator';

export class SubmitResolutionDto {
  @ApiProperty({
    type: [String],
    minItems: 1,
    example: ['https://cdn.example.com/after-1.jpg'],
  })
  @IsArray()
  @ArrayMinSize(1)
  @IsString({ each: true })
  @IsNotEmpty({ each: true })
  @MaxLength(1024, { each: true })
  afterImages: string[];

  @ApiPropertyOptional({ example: 'Đã dọn sạch hiện trường và khơi thông lối đi.' })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  note?: string;
}
