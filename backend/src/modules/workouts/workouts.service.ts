import {
  BadRequestException,
  ForbiddenException,
  HttpException,
  HttpStatus,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  ExerciseMeasurement,
  GymPartner,
  MembershipTier,
  WalletTransactionType,
  WorkoutSessionStatus,
} from '@prisma/client';
import {
  getDailyFitPointsCap,
  getEffectiveMembershipTier,
  getStartOfCurrentDay,
} from '../../common/constants/fitgo.constants';
import { PrismaService } from '../../prisma/prisma.service';
import { RedisService } from '../../redis/redis.service';
import { WalletService } from '../wallet/wallet.service';
import { CreateWorkoutSessionDto } from './dto/create-workout-session.dto';
import { StartWorkoutSessionDto } from './dto/start-workout-session.dto';

interface LockedWalletRow {
  id: string;
  balance_fit_points: number;
  lifetime_earned: number;
}

interface LockedUserQuotaRow {
  id: string;
  membership_tier: MembershipTier;
  membership_expires_at: Date | null;
  ai_turns_remaining: number;
  home_gym_id: string | null;
  profile_completed: boolean;
}

interface CachedLeaderboardEntry {
  rank: number;
  userId: string;
  fullName: string;
  membershipTier: MembershipTier;
  streakDays: number;
  aiAccuracy: number;
  fitPoints: number;
}

@Injectable()
export class WorkoutsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
    private readonly walletService: WalletService,
  ) {}

  async getExercises() {
    const exercises = await this.prisma.exercise.findMany({
      where: { isActive: true },
      orderBy: { sortOrder: 'asc' },
    });
    return { exercises };
  }

  async getTodayPlan(userId: string) {
    const [user, exercises, wallet] = await Promise.all([
      this.prisma.user.findUnique({
        where: { id: userId },
        select: {
          id: true,
          experienceLevel: true,
          fitnessGoal: true,
          sessionsPerWeek: true,
          profileCompleted: true,
          streakDays: true,
          membershipTier: true,
          membershipExpiresAt: true,
          aiTurnsRemaining: true,
          targetKcal: true,
          targetProteinG: true,
        },
      }),
      this.prisma.exercise.findMany({
        where: { isActive: true },
        orderBy: { sortOrder: 'asc' },
      }),
      this.walletService.getWalletSummary(userId),
    ]);

    if (!user) {
      throw new NotFoundException('Không tìm thấy hội viên');
    }

    const effectiveTier = getEffectiveMembershipTier(
      user.membershipTier,
      user.membershipExpiresAt,
    );
    const isSamplePlan = !user.profileCompleted;
    const todayFeaturedExercises = exercises.filter((ex) => ex.isTodayFeatured);

    return {
      isSamplePlan,
      planTitle: isSamplePlan
        ? 'Lộ trình chung'
        : `Lộ trình cá nhân hóa (${user.fitnessGoal ?? user.experienceLevel})`,
      effectiveMembershipTier: effectiveTier,
      aiTurnsRemaining: user.aiTurnsRemaining,
      experienceLevel: user.experienceLevel,
      fitnessGoal: user.fitnessGoal ?? 'Giảm mỡ',
      targetKcal: user.targetKcal,
      targetProteinG: user.targetProteinG,
      sessionsPerWeek: user.sessionsPerWeek,
      streakDays: user.streakDays,
      dailyEarned: wallet.dailyEarned,
      dailyCap: wallet.dailyCap,
      remainingDailyCap: wallet.remainingDailyCap,
      todayFeaturedExercises,
      exercises,
    };
  }

  async startSession(userId: string, dto: StartWorkoutSessionDto) {
    const requestedCode = dto.exerciseCode?.trim().toUpperCase();
    let exerciseName = 'AI Pose';
    if (requestedCode) {
      const exercise = await this.prisma.exercise.findUnique({
        where: { code: requestedCode },
        select: { code: true, name: true, isActive: true },
      });
      if (!exercise || !exercise.isActive) {
        throw new BadRequestException(
          `Mã bài tập "${requestedCode}" không hợp lệ`,
        );
      }
      exerciseName = exercise.name;
    }

    const now = new Date();
    const txResult = await this.prisma.$transaction(async (tx) => {
      const lockedUsers = await tx.$queryRaw<LockedUserQuotaRow[]>`
        SELECT id, membership_tier, membership_expires_at, ai_turns_remaining, home_gym_id, profile_completed
        FROM users
        WHERE id = ${userId}
        FOR UPDATE
      `;
      const user = lockedUsers[0];
      if (!user) {
        throw new NotFoundException('Không tìm thấy tài khoản hội viên');
      }

      const effectiveTier = getEffectiveMembershipTier(
        user.membership_tier,
        user.membership_expires_at,
        now,
      );
      const isUnlimited = effectiveTier !== MembershipTier.FREE;
      let nextTurns = user.ai_turns_remaining;

      if (!isUnlimited) {
        if (user.ai_turns_remaining <= 0) {
          throw new ForbiddenException({
            code: 'AI_QUOTA_EXCEEDED',
            message:
              'Bạn đã dùng hết 10 lượt AI miễn phí. Nâng cấp FitGo Premium để tập luyện không giới hạn.',
          });
        }
        nextTurns = user.ai_turns_remaining - 1;
        await tx.user.update({
          where: { id: userId },
          data: { aiTurnsRemaining: nextTurns },
        });
      }

      const session = await tx.workoutSession.create({
        data: {
          userId,
          gymPartnerId: user.home_gym_id,
          title: dto.title?.trim() || `${exerciseName} · AI Pose`,
          durationSec: 0,
          totalReps: 0,
          fitPointsEarned: 0,
          isSamplePlan: !user.profile_completed,
          status: WorkoutSessionStatus.IN_PROGRESS,
          startedAt: now,
        },
      });

      return {
        session,
        isUnlimited,
        aiTurnsRemaining: nextTurns,
        effectiveTier,
      };
    });

    return {
      sessionId: txResult.session.id,
      status: txResult.session.status,
      isUnlimited: txResult.isUnlimited,
      membershipTier: txResult.effectiveTier,
      aiTurnsRemaining: txResult.aiTurnsRemaining,
      startedAt: txResult.session.startedAt,
    };
  }

  async createSession(userId: string, dto: CreateWorkoutSessionDto) {
    // Anti-spam rate limit (max 30 workout submissions per 60s window per user)
    const rateCount = await this.redis.incrementRateCounter(
      `fitgo:rate:workout:${userId}`,
      60,
    );
    if (rateCount > 30) {
      throw new HttpException(
        'Bạn gửi phiên tập quá nhanh, vui lòng đợi một phút rồi thử lại',
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }

    const exerciseCodes = Array.from(
      new Set(dto.aiLogs.map((l) => l.exerciseCode.trim().toUpperCase())),
    );
    const exercises = await this.prisma.exercise.findMany({
      where: { code: { in: exerciseCodes }, isActive: true },
    });
    const exerciseMap = new Map(exercises.map((ex) => [ex.code, ex]));

    for (const code of exerciseCodes) {
      if (!exerciseMap.has(code)) {
        throw new BadRequestException(`Mã bài tập "${code}" không hợp lệ`);
      }
    }

    let requestedRepsTotal = 0;
    let maxHoldSecTotal = 0;
    for (const log of dto.aiLogs) {
      const code = log.exerciseCode.trim().toUpperCase();
      const ex = exerciseMap.get(code)!;
      if (ex.measurementType === ExerciseMeasurement.SECONDS) {
        maxHoldSecTotal += log.repCount;
      } else {
        requestedRepsTotal += log.repCount;
      }
      for (const err of log.postureErrors) {
        if (/data:(image|video)\//i.test(err) || err.length > 120) {
          throw new BadRequestException(
            'Dữ liệu telemetry không được chứa hình ảnh hoặc video; Edge AI chỉ gửi mã lỗi tư thế dạng văn bản ngắn.',
          );
        }
      }
    }

    // Physical plausibility guard against forged hyper-speed telemetry
    if (
      requestedRepsTotal > Math.max(10, dto.durationSec * 2) ||
      maxHoldSecTotal > dto.durationSec + 10
    ) {
      throw new BadRequestException(
        'Số rep/thời lượng giữ không khớp hợp lý với tổng thời gian buổi tập',
      );
    }

    const dailyCap = getDailyFitPointsCap();
    const now = new Date();
    const startOfToday = getStartOfCurrentDay();
    const startOfYesterday = new Date(
      startOfToday.getTime() - 24 * 60 * 60 * 1000,
    );

    const txResult = await this.prisma.$transaction(async (tx) => {
      // Lock wallet first so concurrent session submissions serialize cleanly before reading streak/cap
      const lockedWallets = await tx.$queryRaw<LockedWalletRow[]>`
        SELECT id, balance_fit_points, lifetime_earned
        FROM wallets
        WHERE user_id = ${userId}
        FOR UPDATE
      `;
      const wallet = lockedWallets[0];
      if (!wallet) {
        throw new NotFoundException('Không tìm thấy ví FitPoints');
      }

      const user = await tx.user.findUnique({
        where: { id: userId },
        select: {
          id: true,
          membershipTier: true,
          membershipExpiresAt: true,
          homeGymId: true,
          streakDays: true,
          longestStreak: true,
          lastWorkoutDate: true,
          profileCompleted: true,
        },
      });
      if (!user) {
        throw new NotFoundException('Không tìm thấy tài khoản hội viên');
      }

      const effectiveTier = getEffectiveMembershipTier(
        user.membershipTier,
        user.membershipExpiresAt,
        now,
      );
      const multiplier = effectiveTier !== MembershipTier.FREE ? 2 : 1;
      let rawPoints = 0;
      let totalReps = 0;

      const normalizedLogs = dto.aiLogs.map((entry) => {
        const code = entry.exerciseCode.trim().toUpperCase();
        const ex = exerciseMap.get(code)!;
        totalReps += entry.repCount;
        const entryPoints =
          entry.accuracyScore >= 50 && entry.repCount > 0
            ? entry.repCount * ex.pointsPerRep * multiplier
            : 0;
        rawPoints += entryPoints;

        return {
          userId,
          exerciseId: ex.id,
          exerciseCode: ex.code,
          repCount: entry.repCount,
          accuracyScore: entry.accuracyScore,
          postureErrors: entry.postureErrors,
          avgInferenceMs: entry.avgInferenceMs ?? 28,
          clientPlatform: entry.clientPlatform?.trim() || 'flutter-web',
        };
      });

      const todayEarnedAgg = await tx.walletTransaction.aggregate({
        where: {
          walletId: wallet.id,
          type: WalletTransactionType.WORKOUT_REWARD,
          createdAt: { gte: startOfToday },
        },
        _sum: { amount: true },
      });
      const dailyEarnedBefore = Math.max(0, todayEarnedAgg._sum.amount ?? 0);
      const remainingBefore = Math.max(0, dailyCap - dailyEarnedBefore);
      const pointsAwarded = Math.min(rawPoints, remainingBefore);
      const capped =
        pointsAwarded < rawPoints ||
        (dailyEarnedBefore >= dailyCap && rawPoints > 0);
      const dailyEarnedAfter = dailyEarnedBefore + pointsAwarded;

      let nextStreak = user.streakDays;
      if (!user.lastWorkoutDate) {
        nextStreak = 1;
      } else if (user.lastWorkoutDate < startOfToday) {
        nextStreak =
          user.lastWorkoutDate >= startOfYesterday ? user.streakDays + 1 : 1;
      } else {
        nextStreak = Math.max(1, user.streakDays);
      }
      const nextLongestStreak = Math.max(user.longestStreak, nextStreak);

      const sessionTitle =
        dto.title?.trim() ||
        `Buổi tập Edge AI (${exerciseCodes.join(' + ')})`;

      let session;
      if (dto.sessionId) {
        const existingSession = await tx.workoutSession.findUnique({
          where: { id: dto.sessionId },
        });
        if (
          !existingSession ||
          existingSession.userId !== userId ||
          existingSession.status !== WorkoutSessionStatus.IN_PROGRESS
        ) {
          throw new BadRequestException(
            'Phiên tập không tồn tại hoặc đã hoàn tất trước đó',
          );
        }

        session = await tx.workoutSession.update({
          where: { id: existingSession.id },
          data: {
            title: sessionTitle,
            durationSec: dto.durationSec,
            totalReps,
            fitPointsEarned: pointsAwarded,
            isSamplePlan: dto.isSamplePlan ?? !user.profileCompleted,
            status: WorkoutSessionStatus.COMPLETED,
            completedAt: now,
            aiLogs: {
              create: normalizedLogs,
            },
          },
          include: {
            aiLogs: true,
          },
        });
      } else {
        session = await tx.workoutSession.create({
          data: {
            userId,
            gymPartnerId: user.homeGymId,
            title: sessionTitle,
            durationSec: dto.durationSec,
            totalReps,
            fitPointsEarned: pointsAwarded,
            isSamplePlan: dto.isSamplePlan ?? !user.profileCompleted,
            status: WorkoutSessionStatus.COMPLETED,
            startedAt: new Date(now.getTime() - dto.durationSec * 1000),
            completedAt: now,
            aiLogs: {
              create: normalizedLogs,
            },
          },
          include: {
            aiLogs: true,
          },
        });
      }

      await tx.user.update({
        where: { id: userId },
        data: {
          streakDays: nextStreak,
          longestStreak: nextLongestStreak,
          lastWorkoutDate: now,
        },
      });

      if (pointsAwarded > 0) {
        const balanceAfter = wallet.balance_fit_points + pointsAwarded;
        await tx.wallet.update({
          where: { id: wallet.id },
          data: {
            balanceFitPoints: balanceAfter,
            lifetimeEarned: wallet.lifetime_earned + pointsAwarded,
          },
        });

        await tx.walletTransaction.create({
          data: {
            walletId: wallet.id,
            type: WalletTransactionType.WORKOUT_REWARD,
            amount: pointsAwarded,
            balanceBefore: wallet.balance_fit_points,
            balanceAfter,
            referenceId: session.id,
            description: capped
              ? `Thưởng tập luyện (chạm trần ${dailyCap} FitPoints/ngày): ${sessionTitle}`
              : `Thưởng hoàn thành ${sessionTitle}`,
          },
        });
      }

      return {
        session,
        homeGymId: user.homeGymId,
        rawPoints,
        pointsAwarded,
        multiplier,
        capped,
        dailyEarnedAfter,
        streakDays: nextStreak,
      };
    });

    await this.walletService.setDailyEarnedCache(
      userId,
      txResult.dailyEarnedAfter,
    );
    if (txResult.homeGymId) {
      await this.redis.del(`fitgo:leaderboard:${txResult.homeGymId}`);
    }

    const wallet = await this.walletService.getWalletSummary(userId);
    return {
      session: {
        id: txResult.session.id,
        title: txResult.session.title,
        durationSec: txResult.session.durationSec,
        totalReps: txResult.session.totalReps,
        fitPointsEarned: txResult.session.fitPointsEarned,
        isSamplePlan: txResult.session.isSamplePlan,
        status: txResult.session.status,
        completedAt: txResult.session.completedAt,
      },
      aiLogs: txResult.session.aiLogs,
      rawPoints: txResult.rawPoints,
      pointsAwarded: txResult.pointsAwarded,
      multiplier: txResult.multiplier,
      capped: txResult.capped,
      dailyEarned: txResult.dailyEarnedAfter,
      dailyCap,
      remainingDailyCap: Math.max(0, dailyCap - txResult.dailyEarnedAfter),
      streakDays: txResult.streakDays,
      wallet,
    };
  }

  async getHistory(userId: string) {
    const sessions = await this.prisma.workoutSession.findMany({
      where: { userId, status: WorkoutSessionStatus.COMPLETED },
      include: {
        aiLogs: {
          orderBy: { createdAt: 'asc' },
        },
      },
      orderBy: [{ completedAt: 'desc' }, { createdAt: 'desc' }],
      take: 50,
    });

    const totalSessions = sessions.length;
    const totalReps = sessions.reduce((sum, s) => sum + s.totalReps, 0);
    const totalFitPointsEarned = sessions.reduce(
      (sum, s) => sum + s.fitPointsEarned,
      0,
    );
    const allLogs = sessions.flatMap((s) => s.aiLogs);
    const avgAccuracyScore =
      allLogs.length > 0
        ? Number(
            (
              allLogs.reduce((sum, l) => sum + l.accuracyScore, 0) /
              allLogs.length
            ).toFixed(1),
          )
        : 0;

    return {
      summary: {
        totalSessions,
        totalReps,
        totalFitPointsEarned,
        avgAccuracyScore,
      },
      sessions,
    };
  }

  async getLeaderboard(currentUserId: string, requestedGymId?: string) {
    let gym: GymPartner | null = null;
    if (requestedGymId) {
      gym = await this.prisma.gymPartner.findUnique({
        where: { id: requestedGymId },
      });
      if (!gym) {
        throw new NotFoundException('Không tìm thấy phòng gym đối tác');
      }
    } else {
      const requester = await this.prisma.user.findUnique({
        where: { id: currentUserId },
        select: { homeGymId: true },
      });
      if (requester?.homeGymId) {
        gym = await this.prisma.gymPartner.findUnique({
          where: { id: requester.homeGymId },
        });
      }
      if (!gym) {
        gym = await this.prisma.gymPartner.findFirst({
          orderBy: { createdAt: 'asc' },
        });
      }
    }

    if (!gym) {
      throw new NotFoundException('Không tìm thấy phòng gym đối tác');
    }

    const cacheKey = `fitgo:leaderboard:${gym.id}`;
    const cached = await this.redis.getJson<{
      entries: CachedLeaderboardEntry[];
    }>(cacheKey);

    if (cached && Array.isArray(cached.entries)) {
      return {
        gymPartnerId: gym.id,
        gymName: gym.name,
        source:
          this.redis.getStatus() === 'connected' ? 'redis' : 'memory-cache',
        entries: cached.entries.map((item) => ({
          ...item,
          isCurrentUser: item.userId === currentUserId,
        })),
      };
    }

    const members = await this.prisma.user.findMany({
      where: {
        homeGymId: gym.id,
        role: 'MEMBER',
        isActive: true,
      },
      include: {
        wallet: { select: { balanceFitPoints: true } },
      },
    });

    const memberIds = members.map((m) => m.id);
    const avgAccuracyByUser =
      memberIds.length > 0
        ? await this.prisma.aiLog.groupBy({
            by: ['userId'],
            where: { userId: { in: memberIds } },
            _avg: { accuracyScore: true },
          })
        : [];
    const accuracyMap = new Map(
      avgAccuracyByUser.map((row) => [
        row.userId,
        Math.round(row._avg.accuracyScore ?? 0),
      ]),
    );

    const entries: CachedLeaderboardEntry[] = members
      .map((m) => ({
        rank: 0,
        userId: m.id,
        fullName: m.fullName,
        membershipTier: getEffectiveMembershipTier(
          m.membershipTier,
          m.membershipExpiresAt,
        ),
        streakDays: m.streakDays,
        aiAccuracy: accuracyMap.get(m.id) ?? 0,
        fitPoints: m.wallet?.balanceFitPoints ?? 0,
      }))
      .sort((a, b) => b.fitPoints - a.fitPoints || b.streakDays - a.streakDays)
      .map((item, idx) => ({ ...item, rank: idx + 1 }));

    await this.redis.setJson(cacheKey, { entries }, 30);

    return {
      gymPartnerId: gym.id,
      gymName: gym.name,
      source: 'postgres',
      entries: entries.map((item) => ({
        ...item,
        isCurrentUser: item.userId === currentUserId,
      })),
    };
  }
}
