import { ApiPropertyOptional } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import {
  IsBoolean,
  IsOptional,
  IsString,
  MaxLength,
  MinLength,
  ValidateIf,
} from 'class-validator';

export class UpdateAgencyDto {
  @ApiPropertyOptional({ example: 'Môi trường đô thị Quy Nhơn' })
  @ValidateIf((_obj, value) => value !== undefined)
  @IsString()
  @MinLength(2)
  @MaxLength(255)
  name?: string;

  @ApiPropertyOptional({ example: '02563822111', nullable: true })
  @IsOptional()
  @IsString()
  @MaxLength(30)
  hotline?: string | null;

  @ApiPropertyOptional()
  @Transform(({ obj, key }) => (obj as Record<string, unknown>)[key])
  @ValidateIf((_obj, value) => value !== undefined)
  @IsBoolean()
  isActive?: boolean;
}
