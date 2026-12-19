import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  Post,
  UseGuards,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOperation,
  ApiParam,
  ApiResponse,
  ApiTags,
} from '@nestjs/swagger';
import {
  AuthUserPayload,
  CurrentUser,
} from '../../common/decorators/current-user.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { PremiumGuard } from '../../common/guards/premium.guard';
import { CreateMealLogDto } from './dto/create-meal-log.dto';
import { NutritionService } from './nutrition.service';

@ApiTags('nutrition')
@ApiBearerAuth('bearer')
@UseGuards(JwtAuthGuard, PremiumGuard)
@Controller('nutrition')
export class NutritionController {
  constructor(private readonly nutritionService: NutritionService) {}

  @Get('foods')
  @ApiOperation({
    summary: 'Lấy danh sách thực phẩm Việt kèm kcal/100g & macro (Premium)',
  })
  @ApiResponse({ status: 200, description: 'Danh sách thực phẩm.' })
  @ApiResponse({ status: 403, description: 'Yêu cầu gói FitGo Premium.' })
  async getFoods() {
    return this.nutritionService.getFoods();
  }

  @Get('today')
  @ApiOperation({
    summary:
      'Lấy mục tiêu calo/protein theo hồ sơ và tổng hợp thực phẩm đã ăn hôm nay (UTC+7)',
  })
  @ApiResponse({ status: 200, description: 'Tổng hợp dinh dưỡng hôm nay.' })
  @ApiResponse({ status: 403, description: 'Yêu cầu gói FitGo Premium.' })
  async getToday(@CurrentUser() user: AuthUserPayload) {
    return this.nutritionService.getTodaySummary(user.userId);
  }

  @Post('meals')
  @ApiOperation({
    summary: 'Ghi nhận một món ăn vào nhật ký dinh dưỡng hôm nay (Premium)',
  })
  @ApiResponse({
    status: 201,
    description: 'Lưu bữa ăn và trả tổng calo mới nhất.',
  })
  @ApiResponse({ status: 403, description: 'Yêu cầu gói FitGo Premium.' })
  async logMeal(
    @CurrentUser() user: AuthUserPayload,
    @Body() dto: CreateMealLogDto,
  ) {
    return this.nutritionService.logMeal(user.userId, dto);
  }

  @Delete('meals/:id')
  @ApiOperation({
    summary: 'Xóa một món ăn khỏi nhật ký dinh dưỡng hôm nay (Premium)',
  })
  @ApiParam({ name: 'id', description: 'ID bản ghi bữa ăn' })
  @ApiResponse({ status: 200, description: 'Xóa món ăn thành công.' })
  @ApiResponse({ status: 403, description: 'Không đủ quyền truy cập.' })
  @ApiResponse({ status: 404, description: 'Không tìm thấy bản ghi bữa ăn.' })
  async deleteMeal(
    @CurrentUser() user: AuthUserPayload,
    @Param('id') id: string,
  ) {
    return this.nutritionService.deleteMeal(user.userId, id);
  }
}
