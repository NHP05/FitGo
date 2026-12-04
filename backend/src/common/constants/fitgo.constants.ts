import { ConfigService } from '@nestjs/config';
import { MembershipTier } from '@prisma/client';

export const DEFAULT_DAILY_FITPOINTS_CAP = 500;
export const B2B2C_WELCOME_BONUS_FITPOINTS = 100;
const ICT_OFFSET_MS = 7 * 60 * 60 * 1000;
const DEV_FALLBACK_JWT_SECRET = 'fitgo-local-jwt-secret-2026';

export function getDailyFitPointsCap(): number {
  const parsed = Number(process.env.DAILY_FITPOINTS_CAP);
  return Number.isFinite(parsed) && parsed > 0
    ? Math.floor(parsed)
    : DEFAULT_DAILY_FITPOINTS_CAP;
}

/**
 * Computes midnight (00:00:00.000) in Asia/Ho_Chi_Minh (UTC+7) regardless of server host timezone.
 */
export function getStartOfCurrentDay(): Date {
  const nowIct = new Date(Date.now() + ICT_OFFSET_MS);
  const startOfDayUtcMs =
    Date.UTC(
      nowIct.getUTCFullYear(),
      nowIct.getUTCMonth(),
      nowIct.getUTCDate(),
    ) - ICT_OFFSET_MS;
  return new Date(startOfDayUtcMs);
}

/**
 * Returns YYYY-MM-DD in Asia/Ho_Chi_Minh (UTC+7).
 */
export function getCurrentDateKey(): string {
  const nowIct = new Date(Date.now() + ICT_OFFSET_MS);
  const year = nowIct.getUTCFullYear();
  const month = String(nowIct.getUTCMonth() + 1).padStart(2, '0');
  const day = String(nowIct.getUTCDate()).padStart(2, '0');
  return `${year}-${month}-${day}`;
}

export function getEffectiveMembershipTier(
  tier: MembershipTier,
  expiresAt: Date | null | undefined,
  referenceTime: Date = new Date(),
): MembershipTier {
  if (tier === MembershipTier.FREE) {
    return MembershipTier.FREE;
  }
  if (expiresAt && expiresAt <= referenceTime) {
    return MembershipTier.FREE;
  }
  return tier;
}

export function resolveJwtSecret(configService?: ConfigService): string {
  const secret =
    configService?.get<string>('JWT_SECRET') ?? process.env.JWT_SECRET;
  const isProd = process.env.NODE_ENV === 'production';

  if (
    isProd &&
    (!secret ||
      secret === 'change-me-in-production' ||
      secret === DEV_FALLBACK_JWT_SECRET)
  ) {
    throw new Error(
      'JWT_SECRET must be set to a strong non-default secret in production.',
    );
  }

  return secret || DEV_FALLBACK_JWT_SECRET;
}

export function getUnlockedBenefits(tier: MembershipTier): string[] {
  if (tier === MembershipTier.PREMIUM_B2B2C) {
    return [
      'Không giới hạn AI Pose phân tích 33 điểm khớp (MediaPipe Edge AI)',
      'Mở khóa toàn bộ lộ trình cá nhân hóa theo khuyến nghị ACSM',
      'Thực đơn Macro món Việt tự động điều chỉnh theo buổi tập',
      'Nhân đôi (x2) tốc độ tích lũy FitPoints đổi quà Reward Hub',
    ];
  }
  if (tier === MembershipTier.PREMIUM_B2C) {
    return [
      'Không giới hạn AI Pose sửa tư thế thời gian thực',
      'Thực đơn Macro & Calo bản địa hóa theo mục tiêu',
      'Nhân đôi (x2) tốc độ tích lũy FitPoints mỗi ngày',
    ];
  }
  return [
    'Xem Lịch mẫu tân thủ theo khuyến nghị ACSM',
    'Giới hạn 2 lượt AI Pose/ngày',
    'Tích lũy FitPoints tiêu chuẩn (1x) trong trần ngày',
  ];
}

export interface B2cPlanDefinition {
  planCode: 'MONTHLY_79K' | 'QUARTERLY_199K' | 'YEARLY_599K';
  name: string;
  amountVnd: number;
  priceText: string;
  durationDays: number;
  periodLabel: string;
  highlightNote: string;
  benefits: string[];
}

export const B2C_PLAN_CATALOG: readonly B2cPlanDefinition[] = [
  {
    planCode: 'MONTHLY_79K',
    name: 'Gói 1 Tháng Linh hoạt',
    amountVnd: 79000,
    priceText: '79.000đ',
    durationDays: 30,
    periodLabel: '/tháng',
    highlightNote: 'Phổ biến nhất cho người mới bắt đầu',
    benefits: getUnlockedBenefits(MembershipTier.PREMIUM_B2C),
  },
  {
    planCode: 'QUARTERLY_199K',
    name: 'Gói 3 Tháng Bứt phá',
    amountVnd: 199000,
    priceText: '199.000đ',
    durationDays: 90,
    periodLabel: '/3 tháng',
    highlightNote: 'Tiết kiệm 16% so với gói tháng',
    benefits: getUnlockedBenefits(MembershipTier.PREMIUM_B2C),
  },
  {
    planCode: 'YEARLY_599K',
    name: 'Gói 12 Tháng Kỷ luật',
    amountVnd: 599000,
    priceText: '599.000đ',
    durationDays: 365,
    periodLabel: '/năm',
    highlightNote: 'Chỉ ~50.000đ/tháng',
    benefits: getUnlockedBenefits(MembershipTier.PREMIUM_B2C),
  },
];

export const NON_CASHABLE_POLICY_TEXT =
  'FitPoints chỉ dùng để đổi E-Voucher đối tác trong hệ sinh thái FitGo và không có giá trị quy đổi thành tiền mặt.';
