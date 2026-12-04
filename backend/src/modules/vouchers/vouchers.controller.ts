import {
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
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
import { VoucherCategory } from '@prisma/client';
import {
  AuthUserPayload,
  CurrentUser,
} from '../../common/decorators/current-user.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { ListVouchersQueryDto } from './dto/list-vouchers-query.dto';
import { VouchersService } from './vouchers.service';

@ApiTags('vouchers')
@Controller('vouchers')
export class VouchersController {
  constructor(private readonly vouchersService: VouchersService) {}

  @Get()
  @ApiOperation({
    summary:
      'Lấy danh mục E-Voucher 3 nhóm đối tác (F_AND_B, NUTRITION_MART, APPAREL)',
  })
  @ApiQuery({ name: 'category', required: false, enum: VoucherCategory })
  @ApiResponse({ status: 200, description: 'Danh sách E-Voucher khả dụng.' })
  async listVouchers(@Query() query: ListVouchersQueryDto) {
    return this.vouchersService.listVouchers(query.category);
  }

  @Get('my')
  @ApiBearerAuth('bearer')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({
    summary:
      'Lấy toàn bộ danh sách mã E-Voucher hội viên đã đổi (mới nhất trước) để mở lại QR',
  })
  @ApiResponse({ status: 200, description: 'Danh sách mã E-Voucher đã đổi.' })
  async getMyRedemptions(@CurrentUser() user: AuthUserPayload) {
    return this.vouchersService.getMyRedemptions(user.userId);
  }

  @Post(':id/preview')
  @HttpCode(HttpStatus.OK)
  @ApiBearerAuth('bearer')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({
    summary:
      'Xem trước số dư FitPoints trước -> sau khi đổi E-Voucher (không trừ điểm)',
  })
  @ApiResponse({
    status: 200,
    description: 'Thông tin preview balanceBefore, costFitPoints, balanceAfter.',
  })
  async preview(
    @CurrentUser() user: AuthUserPayload,
    @Param('id') voucherId: string,
  ) {
    return this.vouchersService.previewRedemption(user.userId, voucherId);
  }

  @Post(':id/redeem')
  @ApiBearerAuth('bearer')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({
    summary:
      'Đổi E-Voucher nguyên tử (SELECT FOR UPDATE), trừ FitPoints, giảm tồn kho và sinh mã QR',
  })
  @ApiResponse({
    status: 201,
    description: 'Đổi E-Voucher thành công và phát hành mã QR.',
  })
  @ApiResponse({
    status: 400,
    description: 'Số dư FitPoints không đủ hoặc E-Voucher đã hết tồn kho.',
  })
  async redeem(
    @CurrentUser() user: AuthUserPayload,
    @Param('id') voucherId: string,
  ) {
    return this.vouchersService.redeemVoucher(user.userId, voucherId);
  }
}
