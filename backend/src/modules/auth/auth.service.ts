import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { ExperienceLevel, User, UserRole } from '@prisma/client';
import * as bcrypt from 'bcryptjs';
import {
  getEffectiveMembershipTier,
  getUnlockedBenefits,
} from '../../common/constants/fitgo.constants';
import { PrismaService } from '../../prisma/prisma.service';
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
  ) {}

  private sanitizeUser(user: User) {
    const effectiveTier = getEffectiveMembershipTier(
      user.membershipTier,
      user.membershipExpiresAt,
    );
    return {
      id: user.id,
      email: user.email,
      fullName: user.fullName,
      role: user.role,
      membershipTier: effectiveTier,
      membershipExpiresAt: user.membershipExpiresAt,
      homeGymId: user.homeGymId,
      streakDays: user.streakDays,
      longestStreak: user.longestStreak,
      lastWorkoutDate: user.lastWorkoutDate,
      fitnessGoal: user.fitnessGoal,
      experienceLevel: user.experienceLevel,
      sessionsPerWeek: user.sessionsPerWeek,
      heightCm: user.heightCm,
      weightKg: user.weightKg ? Number(user.weightKg) : null,
      medicalDisclaimerAccepted: user.medicalDisclaimerAccepted,
      medicalDisclaimerAcceptedAt: user.medicalDisclaimerAcceptedAt,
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

    const created = await this.prisma.$transaction(async (tx) => {
      const user = await tx.user.create({
        data: {
          email: normalizedEmail,
          passwordHash,
          fullName: dto.fullName.trim(),
          role: UserRole.MEMBER,
          fitnessGoal: dto.fitnessGoal?.trim() ?? null,
          experienceLevel: dto.experienceLevel ?? ExperienceLevel.BEGINNER,
          sessionsPerWeek: dto.sessionsPerWeek ?? 3,
          medicalDisclaimerAccepted: disclaimerAccepted,
          medicalDisclaimerAcceptedAt: disclaimerAccepted ? new Date() : null,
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

    const isPasswordValid = await bcrypt.compare(dto.password, user.passwordHash);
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

    if (dto.homeGymId) {
      const gym = await this.prisma.gymPartner.findUnique({
        where: { id: dto.homeGymId },
        select: { id: true },
      });
      if (!gym) {
        throw new BadRequestException('Phòng gym đối tác không tồn tại');
      }
    }

    const acceptedNow =
      dto.medicalDisclaimerAccepted === true &&
      !existing.medicalDisclaimerAcceptedAt;

    const hasProfileOnboardingInput =
      dto.fitnessGoal !== undefined ||
      dto.experienceLevel !== undefined ||
      dto.sessionsPerWeek !== undefined ||
      dto.heightCm !== undefined ||
      dto.weightKg !== undefined;

    const updated = await this.prisma.user.update({
      where: { id: userId },
      data: {
        ...(dto.fullName !== undefined && { fullName: dto.fullName.trim() }),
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
        ...(dto.homeGymId !== undefined && { homeGymId: dto.homeGymId }),
        ...(dto.medicalDisclaimerAccepted !== undefined && {
          medicalDisclaimerAccepted: dto.medicalDisclaimerAccepted,
          medicalDisclaimerAcceptedAt: acceptedNow
            ? new Date()
            : dto.medicalDisclaimerAccepted === false
              ? null
              : existing.medicalDisclaimerAcceptedAt,
        }),
        ...(hasProfileOnboardingInput && { profileCompleted: true }),
      },
    });

    const sanitized = this.sanitizeUser(updated);
    return {
      user: sanitized,
      unlockedBenefits: getUnlockedBenefits(sanitized.membershipTier),
    };
  }
}
