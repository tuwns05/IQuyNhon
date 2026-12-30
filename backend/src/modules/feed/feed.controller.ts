import { Controller, Get, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { CurrentUser } from '../../common/decorators/current-user.decorator.js';
import type { AuthUser } from '../../common/types/auth-user.interface.js';
import {
  ListFeedMapQueryDto,
  ListFeedReportsQueryDto,
} from './dto/feed-query.dto.js';
import {
  FeedService,
  type FeedMapResponse,
  type FeedReportsResponse,
} from './feed.service.js';

@ApiTags('Feed')
@ApiBearerAuth()
@Controller('feed')
export class FeedController {
  constructor(private readonly feedService: FeedService) {}

  @Get('reports')
  @ApiOperation({
    summary:
      'List community feed reports (automatically hides PENDING/REJECTED/CANCELLED for citizens)',
  })
  listReports(
    @CurrentUser() user: AuthUser,
    @Query() query: ListFeedReportsQueryDto,
  ): Promise<FeedReportsResponse> {
    return this.feedService.listReports(user, query);
  }

  @Get('map')
  @ApiOperation({
    summary:
      'List report markers inside a map bounding box (automatically hides PENDING for citizens)',
  })
  listMapMarkers(
    @CurrentUser() user: AuthUser,
    @Query() query: ListFeedMapQueryDto,
  ): Promise<FeedMapResponse> {
    return this.feedService.listMapMarkers(user, query);
  }
}
