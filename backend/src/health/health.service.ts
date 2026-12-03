import { Injectable } from '@nestjs/common';
import * as net from 'net';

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
  dbStatus: string;
  redisStatus: string;
  timestamp: string;
}

@Injectable()
export class HealthService {
  /**
   * Probes PostgreSQL and Redis TCP ports with a short timeout so demo startup
   * never crashes when Docker daemon is offline.
   */
  async check(): Promise<HealthResponse> {
    const dbTarget = this.parseHostPort(
      process.env.DATABASE_URL,
      '127.0.0.1',
      5432,
    );
    const redisTarget = this.parseHostPort(
      process.env.REDIS_URL,
      '127.0.0.1',
      6379,
    );

    const [dbUp, redisUp] = await Promise.all([
      this.probeTcp(dbTarget.host, dbTarget.port, 450),
      this.probeTcp(redisTarget.host, redisTarget.port, 450),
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
      dbStatus: dbUp ? 'connected' : 'offline (graceful-fallback)',
      redisStatus: redisUp ? 'connected' : 'offline (graceful-fallback)',
      timestamp: new Date().toISOString(),
    };
  }

  private parseHostPort(
    rawUrl: string | undefined,
    fallbackHost: string,
    fallbackPort: number,
  ): { host: string; port: number } {
    if (!rawUrl) {
      return { host: fallbackHost, port: fallbackPort };
    }
    try {
      const parsed = new URL(rawUrl);
      const host =
        parsed.hostname === 'localhost' ? '127.0.0.1' : parsed.hostname;
      const port = parsed.port ? Number(parsed.port) : fallbackPort;
      return {
        host: host || fallbackHost,
        port: Number.isFinite(port) && port > 0 ? port : fallbackPort,
      };
    } catch {
      return { host: fallbackHost, port: fallbackPort };
    }
  }

  private probeTcp(
    host: string,
    port: number,
    timeoutMs: number,
  ): Promise<boolean> {
    return new Promise((resolve) => {
      const socket = new net.Socket();
      let settled = false;

      const done = (ok: boolean): void => {
        if (settled) return;
        settled = true;
        socket.destroy();
        resolve(ok);
      };

      socket.setTimeout(timeoutMs);
      socket.once('connect', () => done(true));
      socket.once('timeout', () => done(false));
      socket.once('error', () => done(false));

      try {
        socket.connect(port, host);
      } catch {
        done(false);
      }
    });
  }
}
