import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { MembershipTier, SubscriptionOrderStatus } from '@prisma/client';
import * as crypto from 'crypto';
import {
  B2C_PLAN_CATALOG,
  getUnlockedBenefits,
} from '../../common/constants/fitgo.constants';
import { PrismaService } from '../../prisma/prisma.service';
import { CheckoutMockDto } from './dto/checkout-mock.dto';

@Injectable()
export class SubscriptionsService {
  constructor(private readonly prisma: PrismaService) {}

  getPlans() {
    return {
      currency: 'VND',
      plans: B2C_PLAN_CATALOG,
      b2b2cSeparationNote:
        'Các gói B2C dành cho người tập cá nhân thanh toán trực tiếp qua MoMo/ZaloPay/VNPAY. Nếu bạn là hội viên phòng gym đối tác, hãy sử dụng mã kích hoạt B2B2C để được tài trợ miễn phí.',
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
