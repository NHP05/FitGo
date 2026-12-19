import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import {
  ExperienceLevel,
  MembershipTier,
  User,
  UserRole,
} from '@prisma/client';
import * as bcrypt from 'bcryptjs';
import {
  calculateMifflinStJeor,
  FREE_AI_TURNS_DEFAULT,
  getEffectiveMembershipTier,
  getMembershipDaysRemaining,
  getUnlockedBenefits,
  isMembershipExpiringSoon,
} from '../../common/constants/fitgo.constants';
import { PrismaService } from '../../prisma/prisma.service';
import { RedisService } from '../../redis/redis.service';
import { WalletService } from '../wallet/wallet.service';
import { LoginDto } from './dto/login.dto';
import { RegisterDto } from './dto/register.dto';
import { UpdateProfileDto } from './dto/update-profile.dto';

@Injectable()
export class AuthService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly jwtService: JwtService,
    private readonly walletService: WalletService,
    private readonly redis: RedisService,
  ) {}

  private sanitizeUser(user: User) {
    const now = new Date();
    const effectiveTier = getEffectiveMembershipTier(
      user.membershipTier,
      user.membershipExpiresAt,
      now,
    );
    const daysRemaining = getMembershipDaysRemaining(
      user.membershipTier,
      user.membershipExpiresAt,
      now,
    );
    const isExpiringSoon = isMembershipExpiringSoon(
      user.membershipTier,
      user.membershipExpiresAt,
      now,
    );
    const linkedBankDisplay =
      user.linkedBankName && user.linkedBankLast4
        ? `${user.linkedBankName} ••${user.linkedBankLast4}`
        : null;

    return {
      id: user.id,
      email: user.email,
      fullName: user.fullName,
      role: user.role,
      membershipTier: effectiveTier,
      effectiveMembershipTier: effectiveTier,
      membershipExpiresAt: user.membershipExpiresAt,
      daysRemaining,
      isExpiringSoon,
      aiTurnsRemaining: user.aiTurnsRemaining,
      homeGymId: user.homeGymId,
      streakDays: user.streakDays,
      longestStreak: user.longestStreak,
      lastWorkoutDate: user.lastWorkoutDate,
      fitnessGoal: user.fitnessGoal,
      experienceLevel: user.experienceLevel,
      sessionsPerWeek: user.sessionsPerWeek,
      heightCm: user.heightCm,
      weightKg: user.weightKg !== null ? Number(user.weightKg) : null,
      age: user.age,
      gender: user.gender,
      bmi: user.bmi !== null ? Number(user.bmi) : null,
      targetKcal: user.targetKcal,
      targetProteinG: user.targetProteinG,
      linkedBankName: user.linkedBankName,
      linkedBankLast4: user.linkedBankLast4,
      linkedBankDisplay,
      autoRenew: user.autoRenew,
      medicalDisclaimerAccepted: user.medicalDisclaimerAccepted,
      medicalDisclaimerAcceptedAt: user.medicalDisclaimerAcceptedAt,
      privacyConsentAccepted: user.privacyConsentAccepted,
      privacyConsentAcceptedAt: user.privacyConsentAcceptedAt,
      profileCompleted: user.profileCompleted,
      createdAt: user.createdAt,
    };
  }

  private signAccessToken(user: Pick<User, 'id' | 'email' | 'role'>): string {
    return this.jwtService.sign({
      sub: user.id,
      email: user.email,
      role: user.role,
    });
  }

  async register(dto: RegisterDto) {
    const normalizedEmail = dto.email.trim().toLowerCase();
    const existing = await this.prisma.user.findUnique({
      where: { email: normalizedEmail },
      select: { id: true },
    });
    if (existing) {
      throw new ConflictException('Email đã được đăng ký trong hệ thống');
    }

    const passwordHash = await bcrypt.hash(dto.password, 10);
    const disclaimerAccepted = dto.medicalDisclaimerAccepted ?? false;
    const now = new Date();

    const created = await this.prisma.$transaction(async (tx) => {
      const user = await tx.user.create({
        data: {
          email: normalizedEmail,
          passwordHash,
          fullName: dto.fullName.trim(),
          role: UserRole.MEMBER,
          aiTurnsRemaining: FREE_AI_TURNS_DEFAULT,
          fitnessGoal: dto.fitnessGoal?.trim() ?? null,
          experienceLevel: dto.experienceLevel ?? ExperienceLevel.BEGINNER,
          sessionsPerWeek: dto.sessionsPerWeek ?? 3,
          medicalDisclaimerAccepted: disclaimerAccepted,
          medicalDisclaimerAcceptedAt: disclaimerAccepted ? now : null,
          privacyConsentAccepted: disclaimerAccepted,
          privacyConsentAcceptedAt: disclaimerAccepted ? now : null,
          profileCompleted: Boolean(dto.fitnessGoal),
        },
      });

      const wallet = await tx.wallet.create({
        data: {
          userId: user.id,
          balanceFitPoints: 0,
          lifetimeEarned: 0,
          lifetimeSpent: 0,
        },
      });

      return { user, wallet };
    });

    const sanitized = this.sanitizeUser(created.user);
    return {
      accessToken: this.signAccessToken(created.user),
      user: sanitized,
      wallet: await this.walletService.getWalletSummary(created.user.id),
      unlockedBenefits: getUnlockedBenefits(sanitized.membershipTier),
    };
  }

  async login(dto: LoginDto) {
    const normalizedEmail = dto.email.trim().toLowerCase();
    const user = await this.prisma.user.findUnique({
      where: { email: normalizedEmail },
    });
    if (!user || !user.isActive) {
      throw new UnauthorizedException('Email hoặc mật khẩu không chính xác');
    }

    const isPasswordValid = await bcrypt.compare(
      dto.password,
      user.passwordHash,
    );
    if (!isPasswordValid) {
      throw new UnauthorizedException('Email hoặc mật khẩu không chính xác');
    }

    const hasWallet = await this.prisma.wallet.findUnique({
      where: { userId: user.id },
      select: { id: true },
    });
    const walletSummary = hasWallet
      ? await this.walletService.getWalletSummary(user.id)
      : null;

    const sanitized = this.sanitizeUser(user);
    return {
      accessToken: this.signAccessToken(user),
      user: sanitized,
      wallet: walletSummary,
      unlockedBenefits: getUnlockedBenefits(sanitized.membershipTier),
    };
  }

  async getMe(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      include: {
        homeGym: {
          select: {
            id: true,
            name: true,
            district: true,
            address: true,
          },
        },
      },
    });
    if (!user) {
      throw new NotFoundException('Không tìm thấy thông tin người dùng');
    }

    const hasWallet = await this.prisma.wallet.findUnique({
      where: { userId: user.id },
      select: { id: true },
    });

    const sanitized = this.sanitizeUser(user);
    return {
      user: sanitized,
      homeGym: user.homeGym,
      unlockedBenefits: getUnlockedBenefits(sanitized.membershipTier),
      wallet: hasWallet
        ? await this.walletService.getWalletSummary(user.id)
        : null,
    };
  }

  async updateProfile(userId: string, dto: UpdateProfileDto) {
    const existing = await this.prisma.user.findUnique({
      where: { id: userId },
    });
    if (!existing) {
      throw new NotFoundException('Không tìm thấy người dùng');
    }

    let normalizedEmail: string | undefined;
    if (dto.email !== undefined) {
      normalizedEmail = dto.email.trim().toLowerCase();
      if (normalizedEmail !== existing.email) {
        const duplicate = await this.prisma.user.findUnique({
          where: { email: normalizedEmail },
          select: { id: true },
        });
        if (duplicate && duplicate.id !== userId) {
          throw new ConflictException(
            'Email này đã được sử dụng bởi tài khoản khác',
          );
        }
      }
    }

    if (dto.homeGymId) {
      const gym = await this.prisma.gymPartner.findUnique({
        where: { id: dto.homeGymId },
        select: { id: true },
      });
      if (!gym) {
        throw new BadRequestException('Phòng gym đối tác không tồn tại');
      }
    }

    const now = new Date();
    const disclaimerAcceptedNow =
      dto.medicalDisclaimerAccepted === true &&
      !existing.medicalDisclaimerAcceptedAt;
    const privacyAcceptedNow =
      dto.privacyConsentAccepted === true && !existing.privacyConsentAcceptedAt;

    const nextHeight = dto.heightCm ?? existing.heightCm;
    const nextWeight = dto.weightKg ?? existing.weightKg;
    const nextAge = dto.age ?? existing.age;
    const nextGender = dto.gender ?? existing.gender;
    const nextGoal =
      dto.fitnessGoal !== undefined
        ? dto.fitnessGoal.trim()
        : existing.fitnessGoal;

    const computedMetrics =
      nextHeight !== null &&
      nextWeight !== null &&
      nextAge !== null &&
      nextGender !== null &&
      nextGoal !== null &&
      nextGoal.length > 0
        ? calculateMifflinStJeor({
            heightCm: nextHeight,
            weightKg: Number(nextWeight),
            age: nextAge,
            gender: nextGender,
            fitnessGoal: nextGoal,
          })
        : null;

    const hasProfileOnboardingInput =
      dto.fitnessGoal !== undefined ||
      dto.experienceLevel !== undefined ||
      dto.sessionsPerWeek !== undefined ||
      dto.heightCm !== undefined ||
      dto.weightKg !== undefined ||
      dto.age !== undefined ||
      dto.gender !== undefined;

    const updated = await this.prisma.user.update({
      where: { id: userId },
      data: {
        ...(dto.fullName !== undefined && { fullName: dto.fullName.trim() }),
        ...(normalizedEmail !== undefined && { email: normalizedEmail }),
        ...(dto.fitnessGoal !== undefined && {
          fitnessGoal: dto.fitnessGoal.trim(),
        }),
        ...(dto.experienceLevel !== undefined && {
          experienceLevel: dto.experienceLevel,
        }),
        ...(dto.sessionsPerWeek !== undefined && {
          sessionsPerWeek: dto.sessionsPerWeek,
        }),
        ...(dto.heightCm !== undefined && { heightCm: dto.heightCm }),
        ...(dto.weightKg !== undefined && { weightKg: dto.weightKg }),
        ...(dto.age !== undefined && { age: dto.age }),
        ...(dto.gender !== undefined && { gender: dto.gender }),
        ...(computedMetrics && {
          bmi: computedMetrics.bmi,
          targetKcal: computedMetrics.targetKcal,
          targetProteinG: computedMetrics.targetProteinG,
        }),
        ...(dto.homeGymId !== undefined && { homeGymId: dto.homeGymId }),
        ...(dto.medicalDisclaimerAccepted !== undefined && {
          medicalDisclaimerAccepted: dto.medicalDisclaimerAccepted,
          medicalDisclaimerAcceptedAt: disclaimerAcceptedNow
            ? now
            : dto.medicalDisclaimerAccepted === false
              ? null
              : existing.medicalDisclaimerAcceptedAt,
        }),
        ...(dto.privacyConsentAccepted !== undefined && {
          privacyConsentAccepted: dto.privacyConsentAccepted,
          privacyConsentAcceptedAt: privacyAcceptedNow
            ? now
            : dto.privacyConsentAccepted === false
              ? null
              : existing.privacyConsentAcceptedAt,
        }),
        ...(hasProfileOnboardingInput && { profileCompleted: true }),
      },
    });

    const sanitized = this.sanitizeUser(updated);
    return {
      user: sanitized,
      nutritionMetrics: computedMetrics,
      unlockedBenefits: getUnlockedBenefits(sanitized.membershipTier),
    };
  }

  async wipeUserData(userId: string) {
    const existing = await this.prisma.user.findUnique({
      where: { id: userId },
      include: { wallet: { select: { id: true } } },
    });
    if (!existing) {
      throw new NotFoundException('Không tìm thấy tài khoản hội viên');
    }

    const oldHomeGymId = existing.homeGymId;

    const resetUser = await this.prisma.$transaction(async (tx) => {
      await tx.mealLog.deleteMany({ where: { userId } });
      await tx.aiLog.deleteMany({ where: { userId } });
      await tx.workoutSession.deleteMany({ where: { userId } });
      await tx.voucherRedemption.deleteMany({ where: { userId } });
      await tx.subscriptionOrder.deleteMany({ where: { userId } });

      if (existing.wallet) {
        await tx.walletTransaction.deleteMany({
          where: { walletId: existing.wallet.id },
        });
        await tx.wallet.update({
          where: { id: existing.wallet.id },
          data: {
            balanceFitPoints: 0,
            lifetimeEarned: 0,
            lifetimeSpent: 0,
          },
        });
      }

      return tx.user.update({
        where: { id: userId },
        data: {
          membershipTier: MembershipTier.FREE,
          membershipExpiresAt: null,
          aiTurnsRemaining: FREE_AI_TURNS_DEFAULT,
          fitnessGoal: null,
          heightCm: null,
          weightKg: null,
          age: null,
          gender: null,
          bmi: null,
          targetKcal: null,
          targetProteinG: null,
          linkedBankName: null,
          linkedBankLast4: null,
          autoRenew: false,
          profileCompleted: false,
          medicalDisclaimerAccepted: false,
          medicalDisclaimerAcceptedAt: null,
          privacyConsentAccepted: false,
          privacyConsentAcceptedAt: null,
          streakDays: 0,
          longestStreak: 0,
          lastWorkoutDate: null,
          homeGymId: null,
        },
      });
    });

    if (oldHomeGymId) {
      await this.redis.del(`fitgo:leaderboard:${oldHomeGymId}`);
    }
    await this.walletService.setDailyEarnedCache(userId, 0);

    const sanitized = this.sanitizeUser(resetUser);
    return {
      erased: true,
      message:
        'Đã xóa toàn bộ dữ liệu tập luyện, dinh dưỡng, giao dịch và thông tin liên kết của tài khoản.',
      user: sanitized,
      wallet: existing.wallet
        ? await this.walletService.getWalletSummary(userId)
        : null,
      unlockedBenefits: getUnlockedBenefits(sanitized.membershipTier),
    };
  }
}
