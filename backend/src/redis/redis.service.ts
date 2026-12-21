import { Injectable, Logger, OnModuleDestroy } from '@nestjs/common';
import Redis from 'ioredis';

interface MemoryEntry {
  value: string;
  expiresAtMs: number;
}

interface CounterEntry {
  count: number;
  expiresAtMs: number;
}

/**
 * Redis wrapper with automatic reconnect & graceful fallback to In-Memory/PostgreSQL
 * so live demos and API endpoints never crash if Redis is temporarily offline.
 */
@Injectable()
export class RedisService implements OnModuleDestroy {
  private readonly logger = new Logger(RedisService.name);
  private client: Redis | null = null;
  private isReady = false;
  private readonly fallbackStore = new Map<string, MemoryEntry>();
  private readonly fallbackCounters = new Map<string, CounterEntry>();

  constructor() {
    this.initClient();
  }

  private initClient(): void {
    if (process.env.VERCEL === '1' && !process.env.REDIS_URL) {
      this.isReady = false;
      this.client = null;
      return;
    }
    const url = process.env.REDIS_URL || 'redis://127.0.0.1:6379';
    try {
      this.client = new Redis(url, {
        connectTimeout: 800,
        commandTimeout: 600,
        maxRetriesPerRequest: 1,
        enableOfflineQueue: false,
        lazyConnect: true,
        retryStrategy: (times) => (times > 2 ? null : 1000),
      });

      this.client.on('ready', () => {
        this.isReady = true;
        this.logger.log('Redis connected');
      });
      this.client.on('error', () => {
        this.isReady = false;
      });
      this.client.on('close', () => {
        this.isReady = false;
      });

      void this.client.connect().catch(() => {
        this.isReady = false;
      });
    } catch {
      this.isReady = false;
      this.client = null;
    }
  }

  async pingCheck(): Promise<boolean> {
    if (!this.client || this.client.status === 'end') {
      if (this.client) {
        this.client.disconnect(false);
      }
      this.initClient();
    }
    if (!this.client) return false;
    try {
      if (!this.isReady) {
        await this.client.connect().catch(() => undefined);
      }
      const res = await this.client.ping();
      this.isReady = res === 'PONG';
      return this.isReady;
    } catch {
      this.isReady = false;
      return false;
    }
  }

  getStatus(): 'connected' | 'fallback_mode' {
    return this.isReady ? 'connected' : 'fallback_mode';
  }

  async getJson<T>(key: string): Promise<T | null> {
    if (this.isReady && this.client) {
      try {
        const raw = await this.client.get(key);
        if (raw) {
          return JSON.parse(raw) as T;
        }
      } catch {
        this.isReady = false;
      }
    }

    const mem = this.fallbackStore.get(key);
    if (!mem) return null;
    if (Date.now() > mem.expiresAtMs) {
      this.fallbackStore.delete(key);
      return null;
    }
    try {
      return JSON.parse(mem.value) as T;
    } catch {
      return null;
    }
  }

  async setJson(key: string, value: unknown, ttlSec = 60): Promise<void> {
    const serialized = JSON.stringify(value);
    this.fallbackStore.set(key, {
      value: serialized,
      expiresAtMs: Date.now() + ttlSec * 1000,
    });

    if (this.isReady && this.client) {
      try {
        await this.client.set(key, serialized, 'EX', ttlSec);
      } catch {
        this.isReady = false;
      }
    }
  }

  async incrementRateCounter(key: string, windowSec: number): Promise<number> {
    if (this.isReady && this.client) {
      try {
        const count = await this.client.incr(key);
        if (count === 1) {
          await this.client.expire(key, windowSec);
        }
        return count;
      } catch {
        this.isReady = false;
      }
    }

    const now = Date.now();
    const existing = this.fallbackCounters.get(key);
    if (!existing || now > existing.expiresAtMs) {
      this.fallbackCounters.set(key, {
        count: 1,
        expiresAtMs: now + windowSec * 1000,
      });
      return 1;
    }
    existing.count += 1;
    return existing.count;
  }

  async del(...keys: string[]): Promise<void> {
    if (keys.length === 0) return;
    for (const k of keys) {
      this.fallbackStore.delete(k);
    }

    if (this.isReady && this.client) {
      try {
        await this.client.del(...keys);
      } catch {
        this.isReady = false;
      }
    }
  }

  async flushFitGoNamespace(): Promise<void> {
    this.fallbackStore.clear();
    this.fallbackCounters.clear();
    if (!this.isReady || !this.client) return;
    try {
      let cursor = '0';
      do {
        const [nextCursor, keys] = await this.client.scan(
          cursor,
          'MATCH',
          'fitgo:*',
          'COUNT',
          100,
        );
        cursor = nextCursor;
        if (keys.length > 0) {
          await this.client.del(...keys);
        }
      } while (cursor !== '0');
    } catch {
      this.isReady = false;
    }
  }

  async onModuleDestroy(): Promise<void> {
    if (!this.client) return;
    if (this.isReady) {
      await this.client.quit().catch(() => undefined);
    } else {
      this.client.disconnect(false);
    }
  }
}
