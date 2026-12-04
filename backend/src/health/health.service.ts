import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { RedisService } from '../redis/redis.service';

export interface HealthResponse {
  status: 'ok';
  service: string;
  version: string;
  rewardUnit: string;
  stack: {
    runtime: string;
    orm: string;
    database: string;
    cache: string;
    edgeAi: string;
  };
  dbStatus: 'connected' | 'offline';
  redisStatus: 'connected' | 'fallback_mode';
  timestamp: string;
}

@Injectable()
export class HealthService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
  ) {}

  async check(): Promise<HealthResponse> {
    const [dbUp, redisUp] = await Promise.all([
      this.prisma.checkConnection(),
      this.redis.pingCheck(),
    ]);

    return {
      status: 'ok',
      service: 'fitgo-backend',
      version: '1.0.0',
      rewardUnit: 'FitPoints',
      stack: {
        runtime: 'NestJS + TypeScript',
        orm: 'Prisma ORM',
        database: 'PostgreSQL 16',
        cache: 'Redis 7',
        edgeAi: 'MediaPipe / ML Kit Pose (On-Device)',
      },
      dbStatus: dbUp ? 'connected' : 'offline',
      redisStatus: redisUp ? 'connected' : 'fallback_mode',
      timestamp: new Date().toISOString(),
    };
  }
}
