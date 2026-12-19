import {
  CanActivate,
  ExecutionContext,
  ForbiddenException,
  Injectable,
} from '@nestjs/common';
import { MembershipTier } from '@prisma/client';
import { getEffectiveMembershipTier } from '../constants/fitgo.constants';
import { AuthUserPayload } from '../decorators/current-user.decorator';
import { PrismaService } from '../../prisma/prisma.service';

@Injectable()
export class PremiumGuard implements CanActivate {
  constructor(private readonly prisma: PrismaService) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest<{
      user?: AuthUserPayload;
    }>();
    const userPayload = request.user;
    if (!userPayload?.userId) {
      throw new ForbiddenException({
        code: 'PREMIUM_REQUIRED',
        message: 'Tính năng này chỉ dành cho hội viên FitGo Premium.',
      });
    }

    const user = await this.prisma.user.findUnique({
      where: { id: userPayload.userId },
      select: { membershipTier: true, membershipExpiresAt: true },
    });

    if (!user) {
      throw new ForbiddenException({
        code: 'PREMIUM_REQUIRED',
        message: 'Không tìm thấy tài khoản hội viên.',
      });
    }

    const effectiveTier = getEffectiveMembershipTier(
      user.membershipTier,
      user.membershipExpiresAt,
    );

    if (effectiveTier === MembershipTier.FREE) {
      throw new ForbiddenException({
        code: 'PREMIUM_REQUIRED',
        message:
          'Dinh dưỡng cá nhân hóa là tính năng dành riêng cho FitGo Premium. Vui lòng nâng cấp để mở khóa.',
      });
    }

    return true;
  }
}
