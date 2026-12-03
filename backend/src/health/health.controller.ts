import { Controller, Get } from '@nestjs/common';
import { ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import { HealthResponse, HealthService } from './health.service';

@ApiTags('health')
@Controller('health')
export class HealthController {
  constructor(private readonly healthService: HealthService) {}

  @Get()
  @ApiOperation({
    summary: 'Kiểm tra sức khỏe Backend API, PostgreSQL & Redis (Graceful)',
  })
  @ApiResponse({
    status: 200,
    description: 'Trả về thông tin stack chuẩn và trạng thái kết nối hạ tầng.',
  })
  async getHealth(): Promise<HealthResponse> {
    return this.healthService.check();
  }
}
