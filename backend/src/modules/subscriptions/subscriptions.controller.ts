import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Post,
  UseGuards,
} from '@nestjs/common';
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
import { BankSubscribeDto } from './dto/bank-subscribe.dto';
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

  @Get('comparison')
  @ApiOperation({
    summary:
      'Bảng so sánh 7 tính năng giữa gói Free (0đ) và FitGo Premium (79.000đ/tháng)',
  })
  @ApiResponse({
    status: 200,
    description: 'Chi tiết so sánh gói Free vs Premium và ngân hàng hỗ trợ.',
  })
  getComparison() {
    return this.subscriptionsService.getComparison();
  }

  @Post('bank-subscribe')
  @ApiBearerAuth('bearer')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({
    summary:
      'Liên kết ngân hàng (chỉ lưu 4 số cuối), thanh toán gói Premium 79.000đ/tháng và bật gia hạn tự động',
  })
  @ApiResponse({
    status: 201,
    description: 'Kích hoạt FitGo Premium B2C thành công trong 30 ngày.',
  })
  @ApiResponse({ status: 400, description: 'Thông tin ngân hàng không hợp lệ.' })
  async bankSubscribe(
    @CurrentUser() user: AuthUserPayload,
    @Body() dto: BankSubscribeDto,
  ) {
    return this.subscriptionsService.bankSubscribe(user.userId, dto);
  }

  @Post('cancel-auto-renew')
  @HttpCode(HttpStatus.OK)
  @ApiBearerAuth('bearer')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({
    summary:
      'Hủy tự động gia hạn gói tháng (vẫn giữ nguyên quyền lợi Premium đến hết ngày hết hạn)',
  })
  @ApiResponse({ status: 200, description: 'Đã tắt tự động gia hạn.' })
  async cancelAutoRenew(@CurrentUser() user: AuthUserPayload) {
    return this.subscriptionsService.cancelAutoRenew(user.userId);
  }

  @Post('checkout-mock')
  @ApiBearerAuth('bearer')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({
    summary:
      'Thanh toán gói B2C qua cổng ví điện tử và nâng hạng PREMIUM_B2C',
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
