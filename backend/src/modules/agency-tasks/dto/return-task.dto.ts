import { ApiProperty } from '@nestjs/swagger';
import { IsNotEmpty, IsString, MaxLength, MinLength } from 'class-validator';

export class ReturnTaskDto {
  @ApiProperty({
    minLength: 5,
    example: 'Sự cố thuộc phạm vi xử lý của đơn vị điện chiếu sáng.',
  })
  @IsString()
  @IsNotEmpty()
  @MinLength(5)
  @MaxLength(500)
  reason: string;
}
