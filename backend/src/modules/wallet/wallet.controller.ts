import { Controller, Get, UseGuards } from '@nestjs/common';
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
import { WalletService } from './wallet.service';

@ApiTags('wallet')
@ApiBearerAuth('bearer')
@UseGuards(JwtAuthGuard)
@Controller('wallet')
export class WalletController {
  constructor(private readonly walletService: WalletService) {}

  @Get()
  @ApiOperation({
    summary: 'Xem số dư FitPoints, trần điểm thưởng trong ngày và chính sách ví',
  })
  @ApiResponse({
    status: 200,
    description: 'Trả về thông tin ví FitPoints và hạn mức Daily Cap.',
  })
  async getWallet(@CurrentUser() user: AuthUserPayload) {
    return this.walletService.getWalletSummary(user.userId);
  }

  @Get('transactions')
  @ApiOperation({
    summary: 'Lấy sổ cái lịch sử biến động FitPoints (bất biến)',
  })
  @ApiResponse({
    status: 200,
    description: 'Danh sách giao dịch cộng/trừ FitPoints mới nhất trước.',
  })
  async getTransactions(@CurrentUser() user: AuthUserPayload) {
    return this.walletService.getTransactions(user.userId);
  }
}
