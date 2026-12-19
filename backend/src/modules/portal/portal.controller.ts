import {
  Body,
  Controller,
  Get,
  Param,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOperation,
  ApiParam,
  ApiQuery,
  ApiResponse,
  ApiTags,
} from '@nestjs/swagger';
import {
  MembershipCodeStatus,
  UserRole,
  VoucherCategory,
} from '@prisma/client';
import {
  AuthUserPayload,
  CurrentUser,
} from '../../common/decorators/current-user.decorator';
import { Roles } from '../../common/decorators/roles.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { RolesGuard } from '../../common/guards/roles.guard';
import { CreatePortalCodeDto } from './dto/create-portal-code.dto';
import {
  ListPortalCodesQueryDto,
  ListPortalRedemptionsQueryDto,
} from './dto/portal-query.dto';
import { PortalService } from './portal.service';

@ApiTags('portal')
@ApiBearerAuth('bearer')
@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(UserRole.GYM_PARTNER, UserRole.ADMIN)
@Controller('portal')
export class PortalController {
  constructor(private readonly portalService: PortalService) {}

  @Get('dashboard')
  @ApiOperation({
    summary:
      'Thống kê 4 chỉ số KPI thực tế của phòng gym đối tác (chỉ GYM_PARTNER / ADMIN)',
  })
  @ApiResponse({ status: 200, description: 'Thông tin phòng gym và KPI.' })
  @ApiResponse({ status: 403, description: 'Không đủ quyền truy cập.' })
  async getDashboard(@CurrentUser() user: AuthUserPayload) {
    return this.portalService.getDashboard(user.userId, user.role);
  }

  @Get('codes')
  @ApiOperation({
    summary:
      'Danh sách mã B2B2C đã cấp kèm trạng thái AVAILABLE / ACTIVATED và hội viên kích hoạt',
  })
  @ApiQuery({ name: 'status', required: false, enum: MembershipCodeStatus })
  @ApiResponse({ status: 200, description: 'Danh sách mã kích hoạt.' })
  async getCodes(
    @CurrentUser() user: AuthUserPayload,
    @Query() query: ListPortalCodesQueryDto,
  ) {
    return this.portalService.getCodes(user.userId, user.role, query.status);
  }

  @Post('codes')
  @ApiOperation({
    summary: 'Đối tác phòng gym phát hành mã kích hoạt B2B2C mới (AVAILABLE)',
  })
  @ApiResponse({ status: 201, description: 'Tạo mã B2B2C mới thành công.' })
  @ApiResponse({ status: 403, description: 'Hội viên MEMBER bị chặn truy cập.' })
  async createCode(
    @CurrentUser() user: AuthUserPayload,
    @Body() dto: CreatePortalCodeDto,
  ) {
    return this.portalService.createCode(user.userId, user.role, dto);
  }

  @Get('redemptions')
  @ApiOperation({
    summary:
      'Bảng đối soát E-Voucher thời gian thực của hội viên thuộc phòng gym',
  })
  @ApiQuery({ name: 'category', required: false, enum: VoucherCategory })
  @ApiResponse({ status: 200, description: 'Danh sách giao dịch đổi E-Voucher.' })
  async getRedemptions(
    @CurrentUser() user: AuthUserPayload,
    @Query() query: ListPortalRedemptionsQueryDto,
  ) {
    return this.portalService.getRedemptions(
      user.userId,
      user.role,
      query.category,
    );
  }

  @Patch('redemptions/:redemptionCode/use')
  @ApiOperation({
    summary:
      'Xác nhận hội viên đã sử dụng E-Voucher tại quầy (ISSUED → USED, chặn xác nhận lặp 409)',
  })
  @ApiParam({ name: 'redemptionCode', example: 'FG-WS9910' })
  @ApiResponse({
    status: 200,
    description: 'Cập nhật trạng thái USED thành công.',
  })
  @ApiResponse({ status: 404, description: 'Không tìm thấy mã E-Voucher.' })
  @ApiResponse({ status: 409, description: 'Mã đã được sử dụng trước đó.' })
  async markRedemptionUsed(
    @CurrentUser() user: AuthUserPayload,
    @Param('redemptionCode') redemptionCode: string,
  ) {
    return this.portalService.markRedemptionUsed(
      user.userId,
      user.role,
      redemptionCode,
    );
  }
}
