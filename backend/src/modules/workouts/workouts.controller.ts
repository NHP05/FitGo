import {
  Body,
  Controller,
  Get,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOperation,
  ApiQuery,
  ApiResponse,
  ApiTags,
} from '@nestjs/swagger';
import {
  AuthUserPayload,
  CurrentUser,
} from '../../common/decorators/current-user.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CreateWorkoutSessionDto } from './dto/create-workout-session.dto';
import { StartWorkoutSessionDto } from './dto/start-workout-session.dto';
import { WorkoutsService } from './workouts.service';

@ApiTags('workouts')
@Controller('workouts')
export class WorkoutsController {
  constructor(private readonly workoutsService: WorkoutsService) {}

  @Get('exercises')
  @ApiOperation({
    summary:
      'Lấy danh sách 12 bài tập AI thuộc 4 nhóm cơ (Tập chân, Tập ngực, Tập vai, Tập bụng)',
  })
  @ApiResponse({ status: 200, description: 'Danh mục 12 bài tập AI.' })
  async getExercises() {
    return this.workoutsService.getExercises();
  }

  @Get('today-plan')
  @ApiBearerAuth('bearer')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({
    summary:
      'Lấy lộ trình tập luyện hôm nay, 3 bài nổi bật và hạn mức FitPoints ngày',
  })
  @ApiResponse({ status: 200, description: 'Lộ trình hôm nay và hạn mức ngày.' })
  async getTodayPlan(@CurrentUser() user: AuthUserPayload) {
    return this.workoutsService.getTodayPlan(user.userId);
  }

  @Post('sessions/start')
  @ApiBearerAuth('bearer')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({
    summary:
      'Khởi tạo phiên tập AI Pose (trừ nguyên tử 1 lượt nếu gói Free, không giới hạn nếu Premium)',
  })
  @ApiResponse({
    status: 201,
    description: 'Khởi tạo phiên IN_PROGRESS và trả số lượt AI còn lại.',
  })
  @ApiResponse({
    status: 403,
    description: 'Đã dùng hết 10 lượt AI miễn phí (AI_QUOTA_EXCEEDED).',
  })
  async startSession(
    @CurrentUser() user: AuthUserPayload,
    @Body() dto: StartWorkoutSessionDto,
  ) {
    return this.workoutsService.startSession(user.userId, dto);
  }

  @Post('sessions')
  @ApiBearerAuth('bearer')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({
    summary:
      'Ghi nhận phiên tập luyện cùng AI telemetry (không video), cộng FitPoints và kiểm tra Daily Cap',
  })
  @ApiResponse({
    status: 201,
    description:
      'Lưu thành công WorkoutSession, AiLog, cập nhật Daily Streak và cộng FitPoints.',
  })
  @ApiResponse({
    status: 400,
    description: 'Payload không hợp lệ hoặc chứa trường video bị từ chối.',
  })
  async createSession(
    @CurrentUser() user: AuthUserPayload,
    @Body() dto: CreateWorkoutSessionDto,
  ) {
    return this.workoutsService.createSession(user.userId, dto);
  }

  @Get('history')
  @ApiBearerAuth('bearer')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({
    summary: 'Lấy lịch sử các phiên tập và nhật ký telemetry Edge AI',
  })
  @ApiResponse({ status: 200, description: 'Tổng hợp phiên tập và logs.' })
  async getHistory(@CurrentUser() user: AuthUserPayload) {
    return this.workoutsService.getHistory(user.userId);
  }

  @Get('leaderboard')
  @ApiBearerAuth('bearer')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({
    summary: 'Lấy bảng xếp hạng phòng gym (Redis cache TTL ngắn + fallback DB)',
  })
  @ApiQuery({ name: 'gymPartnerId', required: false, type: String })
  @ApiResponse({ status: 200, description: 'Bảng xếp hạng phòng gym.' })
  async getLeaderboard(
    @CurrentUser() user: AuthUserPayload,
    @Query('gymPartnerId') gymPartnerId?: string,
  ) {
    return this.workoutsService.getLeaderboard(user.userId, gymPartnerId);
  }
}
