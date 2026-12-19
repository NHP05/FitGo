import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Patch,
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
import { AuthService } from './auth.service';
import { LoginDto } from './dto/login.dto';
import { RegisterDto } from './dto/register.dto';
import { UpdateProfileDto } from './dto/update-profile.dto';

@ApiTags('auth')
@Controller('auth')
export class AuthController {
  constructor(private readonly authService: AuthService) {}

  @Post('register')
  @ApiOperation({ summary: 'Đăng ký tài khoản hội viên FitGo mới' })
  @ApiResponse({ status: 201, description: 'Đăng ký thành công và cấp JWT.' })
  @ApiResponse({ status: 409, description: 'Email đã tồn tại.' })
  async register(@Body() dto: RegisterDto) {
    return this.authService.register(dto);
  }

  @Post('login')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Đăng nhập hội viên hoặc đối tác phòng gym' })
  @ApiResponse({
    status: 200,
    description: 'Trả về JWT accessToken và hồ sơ.',
  })
  @ApiResponse({ status: 401, description: 'Sai email hoặc mật khẩu.' })
  async login(@Body() dto: LoginDto) {
    return this.authService.login(dto);
  }

  @Get('me')
  @ApiBearerAuth('bearer')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({
    summary:
      'Lấy hồ sơ cá nhân, hạng thành viên, lượt AI, trạng thái gia hạn và ví FitPoints',
  })
  @ApiResponse({ status: 200, description: 'Thông tin chi tiết tài khoản.' })
  async getMe(@CurrentUser() user: AuthUserPayload) {
    return this.authService.getMe(user.userId);
  }

  @Patch('profile')
  @ApiBearerAuth('bearer')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({
    summary:
      'Cập nhật hồ sơ cá nhân, thông số cơ thể (tự tính BMI & Mifflin-St Jeor) và đồng ý quyền riêng tư',
  })
  @ApiResponse({ status: 200, description: 'Cập nhật hồ sơ thành công.' })
  @ApiResponse({ status: 409, description: 'Email mới đã tồn tại.' })
  async updateProfile(
    @CurrentUser() user: AuthUserPayload,
    @Body() dto: UpdateProfileDto,
  ) {
    return this.authService.updateProfile(user.userId, dto);
  }

  @Delete('me/data')
  @ApiBearerAuth('bearer')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({
    summary:
      'Xóa toàn bộ dữ liệu cá nhân của tài khoản (Right to Erasure) và đặt lại trạng thái ban đầu',
  })
  @ApiResponse({
    status: 200,
    description: 'Đã xóa sạch dữ liệu lịch sử tập, dinh dưỡng, ngân hàng và ví.',
  })
  async wipeMyData(@CurrentUser() user: AuthUserPayload) {
    return this.authService.wipeUserData(user.userId);
  }
}
