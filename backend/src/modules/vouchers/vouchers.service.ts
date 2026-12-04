import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  VoucherCategory,
  VoucherRedemptionStatus,
  WalletTransactionType,
} from '@prisma/client';
import * as crypto from 'crypto';
import { PrismaService } from '../../prisma/prisma.service';
import { RedisService } from '../../redis/redis.service';

interface LockedWalletRow {
  id: string;
  balance_fit_points: number;
  lifetime_spent: number;
}

interface LockedVoucherRow {
  id: string;
  code: string;
  category: VoucherCategory;
  partner_name: string;
  title: string;
  discount_label: string | null;
  cost_fit_points: number;
  stock: number;
  is_active: boolean;
  valid_until: Date | null;
}

@Injectable()
export class VouchersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
  ) {}

  private cacheKeyForCategory(category?: VoucherCategory): string {
    return `fitgo:vouchers:list:${category ?? 'ALL'}`;
  }

  private async invalidateVoucherCaches(category: VoucherCategory): Promise<void> {
    await this.redis.del(
      this.cacheKeyForCategory(undefined),
      this.cacheKeyForCategory(category),
    );
  }

  private async findVoucherByIdOrCode(idOrCode: string) {
    return this.prisma.voucher.findFirst({
      where: {
        OR: [{ id: idOrCode }, { code: idOrCode }],
      },
    });
  }

  async listVouchers(category?: VoucherCategory) {
    const cacheKey = this.cacheKeyForCategory(category);
    const cached = await this.redis.getJson<{ vouchers: unknown[] }>(cacheKey);
    if (cached && Array.isArray(cached.vouchers)) {
      return {
        category: category ?? 'ALL',
        vouchers: cached.vouchers,
      };
    }

    const vouchers = await this.prisma.voucher.findMany({
      where: {
        isActive: true,
        ...(category ? { category } : {}),
      },
      orderBy: [{ category: 'asc' }, { costFitPoints: 'asc' }],
    });

    await this.redis.setJson(cacheKey, { vouchers }, 60);
    return {
      category: category ?? 'ALL',
      vouchers,
    };
  }

  async previewRedemption(userId: string, voucherIdOrCode: string) {
    const [wallet, voucher] = await Promise.all([
      this.prisma.wallet.findUnique({ where: { userId } }),
      this.findVoucherByIdOrCode(voucherIdOrCode),
    ]);

    if (!wallet) {
      throw new NotFoundException('Không tìm thấy ví FitPoints');
    }
    if (!voucher || !voucher.isActive) {
      throw new NotFoundException('Không tìm thấy ưu đãi E-Voucher');
    }

    const now = new Date();
    const isNotExpired = !voucher.validUntil || voucher.validUntil >= now;
    const balanceBefore = wallet.balanceFitPoints;
    const balanceAfter = balanceBefore - voucher.costFitPoints;
    const canRedeem =
      balanceAfter >= 0 && voucher.stock > 0 && voucher.isActive && isNotExpired;

    return {
      voucherId: voucher.id,
      voucherCode: voucher.code,
      category: voucher.category,
      partnerName: voucher.partnerName,
      title: voucher.title,
      discountLabel: voucher.discountLabel,
      costFitPoints: voucher.costFitPoints,
      balanceBefore,
      balanceAfter,
      stock: voucher.stock,
      canRedeem,
      missingPoints: balanceAfter < 0 ? Math.abs(balanceAfter) : 0,
    };
  }

  async redeemVoucher(userId: string, voucherIdOrCode: string) {
    const targetVoucher = await this.findVoucherByIdOrCode(voucherIdOrCode);
    if (!targetVoucher) {
      throw new NotFoundException('Không tìm thấy ưu đãi E-Voucher');
    }

    const now = new Date();

    const result = await this.prisma.$transaction(async (tx) => {
      // Row-level locks prevent concurrent double-spend and negative stock/balance
      const lockedWallets = await tx.$queryRaw<LockedWalletRow[]>`
        SELECT id, balance_fit_points, lifetime_spent
        FROM wallets
        WHERE user_id = ${userId}
        FOR UPDATE
      `;
      const wallet = lockedWallets[0];

      const lockedVouchers = await tx.$queryRaw<LockedVoucherRow[]>`
        SELECT id, code, category, partner_name, title, discount_label, cost_fit_points, stock, is_active, valid_until
        FROM vouchers
        WHERE id = ${targetVoucher.id}
        FOR UPDATE
      `;
      const voucher = lockedVouchers[0];

      if (!wallet) {
        throw new NotFoundException('Không tìm thấy ví FitPoints');
      }
      if (!voucher || !voucher.is_active) {
        throw new NotFoundException('Ưu đãi E-Voucher không tồn tại hoặc đã ngừng phát hành');
      }
      if (voucher.valid_until && voucher.valid_until < now) {
        throw new BadRequestException('Ưu đãi E-Voucher đã hết hạn sử dụng');
      }
      if (voucher.stock <= 0) {
        throw new BadRequestException('Ưu đãi E-Voucher đã hết tồn kho');
      }
      if (wallet.balance_fit_points < voucher.cost_fit_points) {
        throw new BadRequestException({
          message: 'Số dư FitPoints không đủ để đổi ưu đãi này',
          missingPoints: voucher.cost_fit_points - wallet.balance_fit_points,
          balanceBefore: wallet.balance_fit_points,
          costFitPoints: voucher.cost_fit_points,
        });
      }

      const user = await tx.user.findUnique({
        where: { id: userId },
        select: { homeGymId: true },
      });

      const balanceBefore = wallet.balance_fit_points;
      const balanceAfter = balanceBefore - voucher.cost_fit_points;
      const partnerPrefix = voucher.partner_name
        .replace(/[^A-Za-z0-9]/g, '')
        .slice(0, 2)
        .toUpperCase()
        .padEnd(2, 'X');
      const redemptionCode = `FG-${partnerPrefix}-${crypto.randomBytes(4).toString('hex').toUpperCase()}`;
      const qrPayload = `FITGO:VOUCHER:${redemptionCode}`;
      const expiresAt = new Date(now.getTime() + 14 * 24 * 60 * 60 * 1000);

      await tx.wallet.update({
        where: { id: wallet.id },
        data: {
          balanceFitPoints: balanceAfter,
          lifetimeSpent: wallet.lifetime_spent + voucher.cost_fit_points,
        },
      });

      await tx.voucher.update({
        where: { id: voucher.id },
        data: {
          stock: { decrement: 1 },
        },
      });

      const redemption = await tx.voucherRedemption.create({
        data: {
          redemptionCode,
          qrPayload,
          userId,
          voucherId: voucher.id,
          gymPartnerId: user?.homeGymId ?? null,
          costFitPoints: voucher.cost_fit_points,
          balanceBefore,
          balanceAfter,
          status: VoucherRedemptionStatus.ISSUED,
          redeemedAt: now,
          expiresAt,
        },
      });

      await tx.walletTransaction.create({
        data: {
          walletId: wallet.id,
          type: WalletTransactionType.VOUCHER_REDEEM,
          amount: -voucher.cost_fit_points,
          balanceBefore,
          balanceAfter,
          referenceId: redemption.id,
          description: `Đổi E-Voucher ${voucher.partner_name}: ${voucher.title}`,
        },
      });

      return {
        redemption,
        homeGymId: user?.homeGymId ?? null,
        voucher: {
          id: voucher.id,
          code: voucher.code,
          category: voucher.category,
          partnerName: voucher.partner_name,
          title: voucher.title,
          discountLabel: voucher.discount_label,
        },
      };
    });

    await this.invalidateVoucherCaches(result.voucher.category);
    if (result.homeGymId) {
      await this.redis.del(`fitgo:leaderboard:${result.homeGymId}`);
    }

    return {
      id: result.redemption.id,
      redemptionCode: result.redemption.redemptionCode,
      qrPayload: result.redemption.qrPayload,
      costFitPoints: result.redemption.costFitPoints,
      balanceBefore: result.redemption.balanceBefore,
      balanceAfter: result.redemption.balanceAfter,
      status: result.redemption.status,
      redeemedAt: result.redemption.redeemedAt,
      expiresAt: result.redemption.expiresAt,
      voucher: result.voucher,
    };
  }

  async getMyRedemptions(userId: string) {
    const redemptions = await this.prisma.voucherRedemption.findMany({
      where: { userId },
      include: {
        voucher: {
          select: {
            id: true,
            code: true,
            category: true,
            partnerName: true,
            title: true,
            discountLabel: true,
          },
        },
        gymPartner: {
          select: {
            id: true,
            name: true,
          },
        },
      },
      orderBy: [{ redeemedAt: 'desc' }, { id: 'desc' }],
    });

    return {
      total: redemptions.length,
      redemptions,
    };
  }
}
