import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  InternalServerErrorException,
  NotFoundException,
} from '@nestjs/common';
import {
  GymPartnerStatus,
  MembershipCodeStatus,
  UserRole,
  VoucherCategory,
  VoucherRedemptionStatus,
} from '@prisma/client';
import * as crypto from 'crypto';
import { PrismaService } from '../../prisma/prisma.service';
import { CreatePortalCodeDto } from './dto/create-portal-code.dto';

@Injectable()
export class PortalService {
  constructor(private readonly prisma: PrismaService) {}

  private async resolvePartnerGym(userId: string, role: UserRole) {
    if (role === UserRole.ADMIN) {
      const gym = await this.prisma.gymPartner.findFirst({
        orderBy: { createdAt: 'asc' },
      });
      if (!gym) {
        throw new NotFoundException('Không tìm thấy phòng gym đối tác');
      }
      return gym;
    }

    const gym = await this.prisma.gymPartner.findFirst({
      where: { ownerUserId: userId },
      orderBy: { createdAt: 'asc' },
    });
    if (!gym) {
      throw new NotFoundException(
        'Tài khoản đối tác chưa được gán quyền quản lý phòng gym nào',
      );
    }
    return gym;
  }

  async getDashboard(userId: string, role: UserRole) {
    const gym = await this.resolvePartnerGym(userId, role);

    const [
      totalCodesCount,
      activatedCodesCount,
      availableCodesCount,
      gymMembersCount,
      retainedMembersCount,
      voucherRedemptionsCount,
      redemptionPointsAgg,
    ] = await Promise.all([
      this.prisma.membershipCode.count({ where: { gymPartnerId: gym.id } }),
      this.prisma.membershipCode.count({
        where: { gymPartnerId: gym.id, status: MembershipCodeStatus.ACTIVATED },
      }),
      this.prisma.membershipCode.count({
        where: { gymPartnerId: gym.id, status: MembershipCodeStatus.AVAILABLE },
      }),
      this.prisma.user.count({
        where: { homeGymId: gym.id, role: UserRole.MEMBER },
      }),
      this.prisma.user.count({
        where: {
          homeGymId: gym.id,
          role: UserRole.MEMBER,
          streakDays: { gte: 3 },
        },
      }),
      this.prisma.voucherRedemption.count({ where: { gymPartnerId: gym.id } }),
      this.prisma.voucherRedemption.aggregate({
        where: { gymPartnerId: gym.id },
        _sum: { costFitPoints: true },
      }),
    ]);

    const activationRate =
      totalCodesCount > 0
        ? Number(((activatedCodesCount / totalCodesCount) * 100).toFixed(1))
        : 0;
    const retentionRate =
      gymMembersCount > 0
        ? Number(((retainedMembersCount / gymMembersCount) * 100).toFixed(1))
        : 0;

    // Estimated B2B revenue: monthly partner SaaS fee + 15,000 VND affiliate share per voucher redemption
    const saasFeeVnd =
      gym.partnerTier === 'PRO'
        ? 2000000
        : gym.partnerTier === 'STANDARD'
          ? 1000000
          : 500000;
    const estimatedCommissionVnd =
      saasFeeVnd + voucherRedemptionsCount * 15000;

    return {
      gymPartner: {
        id: gym.id,
        name: gym.name,
        district: gym.district,
        address: gym.address,
        partnerTier: gym.partnerTier,
        memberQuota: gym.memberQuota,
      },
      kpis: {
        activatedMembersCount: activatedCodesCount,
        gymMembersCount,
        totalQuota: gym.memberQuota,
        totalCodesCount,
        availableCodesCount,
        activationRate,
        retentionRate,
        voucherRedemptionsCount,
        totalFitPointsRedeemed: redemptionPointsAgg._sum.costFitPoints ?? 0,
        estimatedCommissionVnd,
      },
    };
  }

  async getCodes(
    userId: string,
    role: UserRole,
    status?: MembershipCodeStatus,
  ) {
    const gym = await this.resolvePartnerGym(userId, role);

    const codes = await this.prisma.membershipCode.findMany({
      where: {
        gymPartnerId: gym.id,
        ...(status ? { status } : {}),
      },
      include: {
        activatedBy: {
          select: {
            id: true,
            fullName: true,
            email: true,
          },
        },
      },
      orderBy: [{ createdAt: 'desc' }, { code: 'asc' }],
    });

    return {
      gymPartnerId: gym.id,
      gymName: gym.name,
      total: codes.length,
      codes,
    };
  }

  async createCode(userId: string, role: UserRole, dto: CreatePortalCodeDto) {
    const gym = await this.resolvePartnerGym(userId, role);
    if (gym.status !== GymPartnerStatus.ACTIVE) {
      throw new BadRequestException(
        'Phòng gym hiện đang tạm ngưng hoạt động, không thể cấp mã mới',
      );
    }

    const shortTag = gym.codePrefix
      .replace(/[^A-Z0-9]/gi, '')
      .slice(0, 5)
      .toUpperCase();
    const expiresAt = new Date(Date.now() + 365 * 24 * 60 * 60 * 1000);
    const planName =
      dto.planName?.trim() ||
      (dto.durationDays >= 365
        ? 'Gói Hội Viên 12 Tháng (FitGo Premium B2B2C)'
        : 'Gói Hội Viên B2B2C (FitGo Premium)');

    for (let attempt = 0; attempt < 5; attempt++) {
      const randomSuffix = crypto.randomBytes(2).toString('hex').toUpperCase();
      const generatedCode = `FG-${shortTag}-${randomSuffix}`;
      const existing = await this.prisma.membershipCode.findUnique({
        where: { code: generatedCode },
        select: { id: true },
      });
      if (existing) continue;

      const created = await this.prisma.membershipCode.create({
        data: {
          code: generatedCode,
          gymPartnerId: gym.id,
          planName,
          durationDays: dto.durationDays,
          bonusFitPoints: dto.bonusFitPoints ?? 100,
          status: MembershipCodeStatus.AVAILABLE,
          note: dto.note?.trim() || `Cấp tại quầy lễ tân ${gym.name}`,
          expiresAt,
        },
      });

      return created;
    }

    throw new InternalServerErrorException(
      'Không thể sinh mã kích hoạt duy nhất, vui lòng thử lại',
    );
  }

  async getRedemptions(
    userId: string,
    role: UserRole,
    category?: VoucherCategory,
  ) {
    const gym = await this.resolvePartnerGym(userId, role);

    const redemptions = await this.prisma.voucherRedemption.findMany({
      where: {
        gymPartnerId: gym.id,
        ...(category ? { voucher: { category } } : {}),
      },
      include: {
        user: {
          select: {
            id: true,
            fullName: true,
            email: true,
          },
        },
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
      },
      orderBy: [{ redeemedAt: 'desc' }, { id: 'desc' }],
    });

    return {
      gymPartnerId: gym.id,
      gymName: gym.name,
      total: redemptions.length,
      redemptions,
    };
  }

  async markRedemptionUsed(
    userId: string,
    role: UserRole,
    redemptionCode: string,
  ) {
    const gym = await this.resolvePartnerGym(userId, role);
    const normalizedCode = redemptionCode.trim().toUpperCase();

    const existing = await this.prisma.voucherRedemption.findUnique({
      where: { redemptionCode: normalizedCode },
    });
    if (!existing) {
      throw new NotFoundException(
        `Không tìm thấy mã E-Voucher "${normalizedCode}"`,
      );
    }

    if (
      role !== UserRole.ADMIN &&
      existing.gymPartnerId &&
      existing.gymPartnerId !== gym.id
    ) {
      throw new ForbiddenException(
        'Mã E-Voucher này không thuộc phạm vi phòng gym của bạn',
      );
    }

    if (existing.status === VoucherRedemptionStatus.USED) {
      throw new ConflictException(
        `Mã E-Voucher "${normalizedCode}" đã được xác nhận sử dụng trước đó`,
      );
    }

    if (existing.status === VoucherRedemptionStatus.EXPIRED) {
      throw new BadRequestException(
        `Mã E-Voucher "${normalizedCode}" đã hết hạn sử dụng`,
      );
    }

    const updated = await this.prisma.voucherRedemption.update({
      where: { id: existing.id },
      data: {
        status: VoucherRedemptionStatus.USED,
        usedAt: new Date(),
      },
      include: {
        user: {
          select: {
            id: true,
            fullName: true,
            email: true,
          },
        },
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
      },
    });

    return {
      redemption: updated,
      message: `Đã xác nhận sử dụng E-Voucher ${updated.redemptionCode}`,
    };
  }
}
