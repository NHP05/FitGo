import {
  Body,
  Controller,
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
import { B2b2cService } from './b2b2c.service';
import { ActivateCodeDto } from './dto/activate-code.dto';

@ApiTags('b2b2c')
@ApiBearerAuth('bearer')
@UseGuards(JwtAuthGuard)
@Controller('b2b2c')
export class B2b2cController {
  constructor(private readonly b2b2cService: B2b2cService) {}

  @Post('activate')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary:
      'Hội viên kích hoạt mã B2B2C từ phòng gym đối tác để mở khóa Premium và cộng thưởng chào mừng',
  })
  @ApiResponse({
    status: 200,
    description: 'Kích hoạt thành công, nâng hạng PREMIUM_B2B2C.',
  })
  @ApiResponse({ status: 400, description: 'Mã đã hết hạn hoặc bị thu hồi.' })
  @ApiResponse({ status: 404, description: 'Không tìm thấy mã kích hoạt.' })
  @ApiResponse({ status: 409, description: 'Mã kích hoạt đã được sử dụng.' })
  async activate(
    @CurrentUser() user: AuthUserPayload,
    @Body() dto: ActivateCodeDto,
  ) {
    return this.b2b2cService.activateCode(user.userId, dto);
  }
}
