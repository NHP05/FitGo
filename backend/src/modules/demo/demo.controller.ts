import { Controller, HttpCode, HttpStatus, Post } from '@nestjs/common';
import { ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import { DemoService } from './demo.service';

@ApiTags('demo')
@Controller('demo')
export class DemoController {
  constructor(private readonly demoService: DemoService) {}

  @Post('reset')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary:
      'Khôi phục nhanh dữ liệu seed chuẩn trước khi demo (chỉ mở khi ENABLE_DEMO_RESET=true)',
  })
  @ApiResponse({ status: 200, description: 'Khôi phục dữ liệu mẫu thành công.' })
  @ApiResponse({
    status: 403,
    description: 'Bị chặn vì ENABLE_DEMO_RESET không bật.',
  })
  async resetDemo() {
    return this.demoService.resetDemoData();
  }
}
