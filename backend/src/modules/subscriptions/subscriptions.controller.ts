import { Body, Controller, Get, Post, UseGuards } from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOperation,
  ApiResponse,
  ApiTags,
} from '@nestjs/swagger';
import {
  AuthUserPayload,
  CurrentUser,
} from '../../common/decorators/current-user.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CheckoutMockDto } from './dto/checkout-mock.dto';
import { SubscriptionsService } from './subscriptions.service';

@ApiTags('subscriptions')
@Controller('subscriptions')
export class SubscriptionsController {
  constructor(private readonly subscriptionsService: SubscriptionsService) {}

  @Get('plans')
  @ApiOperation({
    summary:
      'Lấy bảng giá gói cá nhân B2C (79k/tháng, 199k/3 tháng, 599k/năm) tách biệt với B2B2C',
  })
  @ApiResponse({ status: 200, description: 'Danh sách các gói B2C.' })
  getPlans() {
    return this.subscriptionsService.getPlans();
  }

  @Post('checkout-mock')
  @ApiBearerAuth('bearer')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({
    summary:
      'Giả lập thanh toán gói B2C qua MoMo/ZaloPay/VNPAY và nâng hạng PREMIUM_B2C',
  })
  @ApiResponse({
    status: 201,
    description: 'Tạo đơn thanh toán thành công và mở khóa PREMIUM_B2C.',
  })
  async checkoutMock(
    @CurrentUser() user: AuthUserPayload,
    @Body() dto: CheckoutMockDto,
  ) {
    return this.subscriptionsService.checkoutMock(user.userId, dto);
  }
}
