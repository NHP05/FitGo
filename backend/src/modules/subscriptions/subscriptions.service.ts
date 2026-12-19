import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  B2cPlanCode,
  MembershipTier,
  PaymentProvider,
  SubscriptionOrderStatus,
} from '@prisma/client';
import * as crypto from 'crypto';
import {
  B2C_PLAN_CATALOG,
  getEffectiveMembershipTier,
  getMembershipDaysRemaining,
  getUnlockedBenefits,
  PLAN_COMPARISON_ROWS,
  SUPPORTED_BANKS,
} from '../../common/constants/fitgo.constants';
import { PrismaService } from '../../prisma/prisma.service';
import { BankSubscribeDto } from './dto/bank-subscribe.dto';
import { CheckoutMockDto } from './dto/checkout-mock.dto';

@Injectable()
export class SubscriptionsService {
  constructor(private readonly prisma: PrismaService) {}

  getPlans() {
    return {
      currency: 'VND',
      plans: B2C_PLAN_CATALOG,
      b2b2cSeparationNote:
        'Các gói B2C dành cho người tập cá nhân. Nếu bạn là hội viên phòng gym đối tác, hãy nhập mã kích hoạt B2B2C để được tài trợ miễn phí.',
    };
  }

  getComparison() {
    return {
      currency: 'VND',
      freePlan: {
        name: 'Free',
        priceVnd: 0,
        priceLabel: '0đ',
      },
      premiumPlan: {
        planCode: B2cPlanCode.MONTHLY_79K,
        name: 'Premium',
        priceVnd: 79000,
        priceLabel: '79.000đ/tháng',
        durationDays: 30,
      },
      rows: PLAN_COMPARISON_ROWS,
      supportedBanks: SUPPORTED_BANKS,
    };
  }

  async bankSubscribe(userId: string, dto: BankSubscribeDto) {
    const digitsOnly = dto.accountNumber.replace(/\D/g, '');
    if (digitsOnly.length < 6) {
      throw new BadRequestException(
        'Số tài khoản/thẻ phải có ít nhất 6 chữ số hợp lệ',
      );
    }

    const last4 = digitsOnly.slice(-4);
    const now = new Date();
    const durationDays = 30;
    const amountVnd = 79000;
    const orderCode = `FG-BANK-${crypto.randomBytes(4).toString('hex').toUpperCase()}`;

    const result = await this.prisma.$transaction(async (tx) => {
      const user = await tx.user.findUnique({
        where: { id: userId },
        select: { id: true, membershipExpiresAt: true },
      });
      if (!user) {
        throw new NotFoundException('Không tìm thấy tài khoản hội viên');
      }

      const baseExpiry =
        user.membershipExpiresAt && user.membershipExpiresAt > now
          ? user.membershipExpiresAt
          : now;
      const newExpiry = new Date(
        baseExpiry.getTime() + durationDays * 24 * 60 * 60 * 1000,
      );

      const order = await tx.subscriptionOrder.create({
        data: {
          orderCode,
          userId,
          planCode: B2cPlanCode.MONTHLY_79K,
          amountVnd,
          durationDays,
          paymentProvider: PaymentProvider.BANK_TRANSFER,
          status: SubscriptionOrderStatus.PAID,
          paidAt: now,
        },
      });

      const updatedUser = await tx.user.update({
        where: { id: userId },
        data: {
          membershipTier: MembershipTier.PREMIUM_B2C,
          membershipExpiresAt: newExpiry,
          linkedBankName: dto.bankName,
          linkedBankLast4: last4,
          autoRenew: true,
        },
      });

      return { order, updatedUser, newExpiry };
    });

    return {
      order: result.order,
      membershipTier: MembershipTier.PREMIUM_B2C,
      membershipExpiresAt: result.newExpiry,
      daysRemaining: getMembershipDaysRemaining(
        MembershipTier.PREMIUM_B2C,
        result.newExpiry,
        now,
      ),
      linkedBankName: dto.bankName,
      linkedBankLast4: last4,
      linkedBankDisplay: `${dto.bankName} ••${last4}`,
      autoRenew: true,
      unlockedBenefits: getUnlockedBenefits(MembershipTier.PREMIUM_B2C),
    };
  }

  async cancelAutoRenew(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true,
        membershipTier: true,
        membershipExpiresAt: true,
        autoRenew: true,
        linkedBankName: true,
        linkedBankLast4: true,
      },
    });
    if (!user) {
      throw new NotFoundException('Không tìm thấy tài khoản hội viên');
    }

    const effectiveTier = getEffectiveMembershipTier(
      user.membershipTier,
      user.membershipExpiresAt,
    );
    if (effectiveTier === MembershipTier.FREE) {
      throw new BadRequestException(
        'Tài khoản hiện đang ở gói Free, không có gói tháng để hủy gia hạn',
      );
    }

    const updated = await this.prisma.user.update({
      where: { id: userId },
      data: { autoRenew: false },
      select: {
        membershipTier: true,
        membershipExpiresAt: true,
        autoRenew: true,
      },
    });

    return {
      cancelled: true,
      membershipTier: effectiveTier,
      membershipExpiresAt: updated.membershipExpiresAt,
      daysRemaining: getMembershipDaysRemaining(
        updated.membershipTier,
        updated.membershipExpiresAt,
      ),
      autoRenew: updated.autoRenew,
      message:
        'Đã tắt tự động gia hạn. Quyền lợi FitGo Premium vẫn được giữ nguyên đến hết ngày hết hạn.',
    };
  }

  async checkoutMock(userId: string, dto: CheckoutMockDto) {
    const plan = B2C_PLAN_CATALOG.find((p) => p.planCode === dto.planCode);
    if (!plan) {
      throw new BadRequestException('Gói đăng ký B2C không hợp lệ');
    }

    const now = new Date();
    const orderCode = `FG-B2C-${crypto.randomBytes(4).toString('hex').toUpperCase()}`;

    const result = await this.prisma.$transaction(async (tx) => {
      const user = await tx.user.findUnique({
        where: { id: userId },
        select: { id: true, membershipExpiresAt: true },
      });
      if (!user) {
        throw new NotFoundException('Không tìm thấy tài khoản hội viên');
      }

      const baseExpiry =
        user.membershipExpiresAt && user.membershipExpiresAt > now
          ? user.membershipExpiresAt
          : now;
      const newExpiry = new Date(
        baseExpiry.getTime() + plan.durationDays * 24 * 60 * 60 * 1000,
      );

      const order = await tx.subscriptionOrder.create({
        data: {
          orderCode,
          userId,
          planCode: dto.planCode,
          amountVnd: plan.amountVnd,
          durationDays: plan.durationDays,
          paymentProvider: dto.paymentProvider,
          status: SubscriptionOrderStatus.PAID,
          paidAt: now,
        },
      });

      await tx.user.update({
        where: { id: userId },
        data: {
          membershipTier: MembershipTier.PREMIUM_B2C,
          membershipExpiresAt: newExpiry,
        },
      });

      return { order, membershipExpiresAt: newExpiry };
    });

    return {
      order: result.order,
      membershipTier: MembershipTier.PREMIUM_B2C,
      membershipExpiresAt: result.membershipExpiresAt,
      unlockedBenefits: getUnlockedBenefits(MembershipTier.PREMIUM_B2C),
    };
  }
}
