import { ApiPropertyOptional } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import { IsBoolean, IsOptional } from 'class-validator';
import { parseOptionalBoolean } from '../../../common/utils/query-transform.util.js';

export class ListAgenciesQueryDto {
  @ApiPropertyOptional({ type: Boolean })
  @Transform(({ obj, key }) =>
    parseOptionalBoolean((obj as Record<string, unknown>)[key]),
  )
  @IsOptional()
  @IsBoolean()
  isActive?: boolean;
}
