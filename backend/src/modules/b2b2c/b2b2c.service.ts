import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  GymPartnerStatus,
  MembershipCodeStatus,
  MembershipTier,
  WalletTransactionType,
} from '@prisma/client';
import { getUnlockedBenefits } from '../../common/constants/fitgo.constants';
import { PrismaService } from '../../prisma/prisma.service';
import { RedisService } from '../../redis/redis.service';
import { WalletService } from '../wallet/wallet.service';
import { ActivateCodeDto } from './dto/activate-code.dto';

interface LockedWalletRow {
  id: string;
  balance_fit_points: number;
  lifetime_earned: number;
  lifetime_spent: number;
}

interface LockedUserRow {
  id: string;
  membership_expires_at: Date | null;
  home_gym_id: string | null;
}

@Injectable()
export class B2b2cService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
    private readonly walletService: WalletService,
  ) {}

  async activateCode(userId: string, dto: ActivateCodeDto) {
    const normalizedCode = dto.code.trim().toUpperCase();
    const now = new Date();

    const txResult = await this.prisma.$transaction(async (tx) => {
      const codeRecord = await tx.membershipCode.findUnique({
        where: { code: normalizedCode },
        include: {
          gymPartner: {
            select: {
              id: true,
              name: true,
              district: true,
              address: true,
              status: true,
            },
          },
        },
      });

      if (!codeRecord) {
        throw new NotFoundException(
          `Mã kích hoạt "${normalizedCode}" không tồn tại trong hệ thống`,
        );
      }

      if (codeRecord.gymPartner.status !== GymPartnerStatus.ACTIVE) {
        throw new BadRequestException(
          'Phòng gym phát hành mã hiện đang tạm ngưng hoạt động',
        );
      }

      if (codeRecord.status === MembershipCodeStatus.ACTIVATED) {
        throw new ConflictException(
          `Mã kích hoạt "${normalizedCode}" đã được sử dụng trước đó`,
        );
      }

      if (
        codeRecord.status === MembershipCodeStatus.REVOKED ||
        codeRecord.status === MembershipCodeStatus.EXPIRED ||
        (codeRecord.expiresAt && codeRecord.expiresAt < now)
      ) {
        throw new BadRequestException(
          `Mã kích hoạt "${normalizedCode}" đã hết hạn hoặc bị thu hồi`,
        );
      }

      // Atomic conditional claim prevents concurrent reuse of the same code
      const claimResult = await tx.membershipCode.updateMany({
        where: {
          id: codeRecord.id,
          status: MembershipCodeStatus.AVAILABLE,
        },
        data: {
          status: MembershipCodeStatus.ACTIVATED,
          activatedByUserId: userId,
          activatedAt: now,
        },
      });

      if (claimResult.count === 0) {
        throw new ConflictException(
          `Mã kích hoạt "${normalizedCode}" đã được sử dụng trước đó`,
        );
      }

      const lockedUsers = await tx.$queryRaw<LockedUserRow[]>`
        SELECT id, membership_expires_at, home_gym_id
        FROM users
        WHERE id = ${userId}
        FOR UPDATE
      `;
      const user = lockedUsers[0];
      if (!user) {
        throw new NotFoundException('Không tìm thấy tài khoản hội viên');
      }

      const baseExpiry =
        user.membership_expires_at && user.membership_expires_at > now
          ? user.membership_expires_at
          : now;
      const newExpiry = new Date(
        baseExpiry.getTime() + codeRecord.durationDays * 24 * 60 * 60 * 1000,
      );

      await tx.user.update({
        where: { id: userId },
        data: {
          membershipTier: MembershipTier.PREMIUM_B2B2C,
          membershipExpiresAt: newExpiry,
          homeGymId: codeRecord.gymPartnerId,
        },
      });

      const welcomeBonus = Math.max(0, codeRecord.bonusFitPoints);
      if (welcomeBonus > 0) {
        const lockedWallets = await tx.$queryRaw<LockedWalletRow[]>`
          SELECT id, balance_fit_points, lifetime_earned, lifetime_spent
          FROM wallets
          WHERE user_id = ${userId}
          FOR UPDATE
        `;
        const wallet = lockedWallets[0];
        if (!wallet) {
          throw new NotFoundException('Không tìm thấy ví FitPoints');
        }

        const balanceBefore = wallet.balance_fit_points;
        const balanceAfter = balanceBefore + welcomeBonus;

        await tx.wallet.update({
          where: { id: wallet.id },
          data: {
            balanceFitPoints: balanceAfter,
            lifetimeEarned: wallet.lifetime_earned + welcomeBonus,
          },
        });

        await tx.walletTransaction.create({
          data: {
            walletId: wallet.id,
            type: WalletTransactionType.ADMIN_ADJUST,
            amount: welcomeBonus,
            balanceBefore,
            balanceAfter,
            referenceId: codeRecord.id,
            description: `Thưởng chào mừng kích hoạt mã B2B2C ${codeRecord.code}`,
          },
        });
      }

      return {
        activatedCode: codeRecord.code,
        durationDays: codeRecord.durationDays,
        welcomeBonusFitPoints: welcomeBonus,
        membershipExpiresAt: newExpiry,
        previousHomeGymId: user.home_gym_id,
        gymPartner: {
          id: codeRecord.gymPartner.id,
          name: codeRecord.gymPartner.name,
          district: codeRecord.gymPartner.district,
          address: codeRecord.gymPartner.address,
        },
      };
    });

    const keysToInvalidate = [`fitgo:leaderboard:${txResult.gymPartner.id}`];
    if (
      txResult.previousHomeGymId &&
      txResult.previousHomeGymId !== txResult.gymPartner.id
    ) {
      keysToInvalidate.push(`fitgo:leaderboard:${txResult.previousHomeGymId}`);
    }
    await this.redis.del(...keysToInvalidate);

    const wallet = await this.walletService.getWalletSummary(userId);

    return {
      membershipTier: MembershipTier.PREMIUM_B2B2C,
      membershipExpiresAt: txResult.membershipExpiresAt,
      activatedCode: txResult.activatedCode,
      durationDays: txResult.durationDays,
      welcomeBonusFitPoints: txResult.welcomeBonusFitPoints,
      gymPartner: txResult.gymPartner,
      unlockedBenefits: getUnlockedBenefits(MembershipTier.PREMIUM_B2B2C),
      wallet,
    };
  }
}
