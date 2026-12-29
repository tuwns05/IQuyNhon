import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsBoolean, IsOptional, IsString, MaxLength } from 'class-validator';

export class VerifyReportDto {
  @ApiProperty({
    example: true,
    description: 'true: Chốt đạt (RESOLVED), false: Yêu cầu làm lại (IN_PROGRESS)',
  })
  @IsBoolean()
  approved: boolean;

  @ApiPropertyOptional({
    example: 'Ảnh sau xử lý chưa rõ hiện trường, vui lòng chụp lại và hoàn thiện.',
  })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  note?: string;
}
