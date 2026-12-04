import { ForbiddenException, Injectable } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import { seedFitGoDatabase } from '../../prisma/seed-data';
import { RedisService } from '../../redis/redis.service';

@Injectable()
export class DemoService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
  ) {}

  async resetDemoData() {
    if (process.env.ENABLE_DEMO_RESET !== 'true') {
      throw new ForbiddenException(
        'Chức năng đặt lại dữ liệu demo chỉ được bật khi ENABLE_DEMO_RESET=true',
      );
    }

    const summary = await seedFitGoDatabase(this.prisma, {
      resetDemoState: true,
    });
    await this.redis.flushFitGoNamespace();

    return {
      reset: true,
      message: 'Đã khôi phục toàn bộ dữ liệu mẫu FitGo về trạng thái sạch',
      summary,
      timestamp: new Date().toISOString(),
    };
  }
}
