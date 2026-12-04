import { RedisService } from '../src/redis/redis.service';

describe('RedisService Graceful Fallback', () => {
  const originalUrl = process.env.REDIS_URL;

  afterAll(() => {
    if (originalUrl === undefined) {
      delete process.env.REDIS_URL;
    } else {
      process.env.REDIS_URL = originalUrl;
    }
  });

  it('falls back to in-memory cache without throwing when Redis is unreachable', async () => {
    process.env.REDIS_URL = 'redis://127.0.0.1:6399';
    const service = new RedisService();

    const alive = await service.pingCheck();
    expect(alive).toBe(false);
    expect(service.getStatus()).toBe('fallback_mode');

    await service.setJson('fitgo:test:fallback', { ok: true, count: 42 }, 30);
    const val = await service.getJson<{ ok: boolean; count: number }>(
      'fitgo:test:fallback',
    );
    expect(val).toEqual({ ok: true, count: 42 });

    await service.del('fitgo:test:fallback');
    expect(await service.getJson('fitgo:test:fallback')).toBeNull();

    await service.onModuleDestroy();
  });
});
