import { Injectable, NotFoundException } from '@nestjs/common';
import { WalletTransactionType } from '@prisma/client';
import {
  getCurrentDateKey,
  getDailyFitPointsCap,
  getStartOfCurrentDay,
  NON_CASHABLE_POLICY_TEXT,
} from '../../common/constants/fitgo.constants';
import { PrismaService } from '../../prisma/prisma.service';
import { RedisService } from '../../redis/redis.service';

@Injectable()
export class WalletService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
  ) {}

  async getDailyEarnedToday(userId: string, walletId: string): Promise<number> {
    const cacheKey = `fitgo:daily_earned:${userId}:${getCurrentDateKey()}`;
    const cached = await this.redis.getJson<{ dailyEarned: number }>(cacheKey);
    if (cached && typeof cached.dailyEarned === 'number') {
      return cached.dailyEarned;
    }

    const agg = await this.prisma.walletTransaction.aggregate({
      where: {
        walletId,
        type: WalletTransactionType.WORKOUT_REWARD,
        createdAt: { gte: getStartOfCurrentDay() },
      },
      _sum: { amount: true },
    });

    const dailyEarned = Math.max(0, agg._sum.amount ?? 0);
    await this.redis.setJson(cacheKey, { dailyEarned }, 300);
    return dailyEarned;
  }

  async setDailyEarnedCache(userId: string, dailyEarned: number): Promise<void> {
    const cacheKey = `fitgo:daily_earned:${userId}:${getCurrentDateKey()}`;
    await this.redis.setJson(cacheKey, { dailyEarned }, 300);
  }

  async getWalletSummary(userId: string) {
    const wallet = await this.prisma.wallet.findUnique({
      where: { userId },
    });
    if (!wallet) {
      throw new NotFoundException('Không tìm thấy ví FitPoints của hội viên');
    }

    const dailyCap = getDailyFitPointsCap();
    const dailyEarned = await this.getDailyEarnedToday(userId, wallet.id);

    return {
      id: wallet.id,
      userId: wallet.userId,
      balanceFitPoints: wallet.balanceFitPoints,
      lifetimeEarned: wallet.lifetimeEarned,
      lifetimeSpent: wallet.lifetimeSpent,
      dailyEarned,
      dailyCap,
      remainingDailyCap: Math.max(0, dailyCap - dailyEarned),
      rewardUnit: 'FitPoints',
      nonCashablePolicy: NON_CASHABLE_POLICY_TEXT,
      updatedAt: wallet.updatedAt,
    };
  }

  async getTransactions(userId: string) {
    const wallet = await this.prisma.wallet.findUnique({
      where: { userId },
      select: { id: true, balanceFitPoints: true },
    });
    if (!wallet) {
      throw new NotFoundException('Không tìm thấy ví FitPoints của hội viên');
    }

    const transactions = await this.prisma.walletTransaction.findMany({
      where: { walletId: wallet.id },
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
      take: 100,
    });

    return {
      walletId: wallet.id,
      balanceFitPoints: wallet.balanceFitPoints,
      rewardUnit: 'FitPoints',
      transactions,
    };
  }
}
