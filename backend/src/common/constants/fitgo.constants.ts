import { ConfigService } from '@nestjs/config';
import { B2cPlanCode, Gender, MembershipTier } from '@prisma/client';

export const FITGO_REWARD_UNIT = 'FitPoints';
export const DEFAULT_DAILY_FITPOINTS_CAP = 500;
export const B2B2C_WELCOME_BONUS_FITPOINTS = 100;
export const FREE_AI_TURNS_DEFAULT = 10;
export const EXPIRING_SOON_DAYS = 3;
const DEV_FALLBACK_JWT_SECRET = 'fitgo-local-jwt-secret-2026';

export const NON_CASHABLE_POLICY_TEXT =
  'FitPoints chỉ dùng để đổi E-Voucher đối tác trong hệ sinh thái FitGo và không có giá trị quy đổi thành tiền mặt.';

export function resolveJwtSecret(config: ConfigService): string {
  const configured = config.get<string>('JWT_SECRET')?.trim();
  if (configured) {
    return configured;
  }
  if (process.env.NODE_ENV === 'production') {
    throw new Error('JWT_SECRET must be configured in production');
  }
  return DEV_FALLBACK_JWT_SECRET;
}

export const FITNESS_GOALS = [
  'Giảm mỡ',
  'Giữ dáng',
  'Tăng cơ',
  'Tập vai',
  'Tập ngực',
  'Tập chân',
  'Tập bụng',
] as const;

export const SUPPORTED_BANKS = [
  'Vietcombank',
  'Techcombank',
  'MB Bank',
  'BIDV',
] as const;

export type SupportedBank = (typeof SUPPORTED_BANKS)[number];

export interface PlanComparisonRow {
  feature: string;
  freeValue: string;
  premiumValue: string;
  freeIncluded: boolean;
  premiumIncluded: boolean;
}

export const PLAN_COMPARISON_ROWS: readonly PlanComparisonRow[] = [
  {
    feature: 'Video hướng dẫn',
    freeValue: '✓',
    premiumValue: '✓',
    freeIncluded: true,
    premiumIncluded: true,
  },
  {
    feature: 'Lộ trình chung',
    freeValue: '✓',
    premiumValue: '✓',
    freeIncluded: true,
    premiumIncluded: true,
  },
  {
    feature: 'AI Pose',
    freeValue: '10 lượt',
    premiumValue: 'Không giới hạn',
    freeIncluded: true,
    premiumIncluded: true,
  },
  {
    feature: 'Lộ trình cá nhân hóa',
    freeValue: '✕',
    premiumValue: '✓',
    freeIncluded: false,
    premiumIncluded: true,
  },
  {
    feature: 'Dinh dưỡng theo hồ sơ',
    freeValue: '✕',
    premiumValue: '✓',
    freeIncluded: false,
    premiumIncluded: true,
  },
  {
    feature: 'Nhập thực phẩm tính calo',
    freeValue: '✕',
    premiumValue: '✓',
    freeIncluded: false,
    premiumIncluded: true,
  },
  {
    feature: 'x2 điểm thưởng',
    freeValue: '✕',
    premiumValue: '✓',
    freeIncluded: false,
    premiumIncluded: true,
  },
];

export interface B2cPlanDefinition {
  planCode: B2cPlanCode;
  name: string;
  amountVnd: number;
  priceText: string;
  periodLabel: string;
  durationDays: number;
  highlightNote: string;
  recommended: boolean;
}

export const B2C_PLAN_CATALOG: readonly B2cPlanDefinition[] = [
  {
    planCode: B2cPlanCode.MONTHLY_79K,
    name: 'Gói 1 Tháng',
    amountVnd: 79000,
    priceText: '79.000đ',
    periodLabel: '/tháng',
    durationDays: 30,
    highlightNote: 'Trải nghiệm toàn bộ AI Pose không giới hạn & dinh dưỡng cá nhân hóa',
    recommended: true,
  },
  {
    planCode: B2cPlanCode.QUARTERLY_199K,
    name: 'Gói 3 Tháng',
    amountVnd: 199000,
    priceText: '199.000đ',
    periodLabel: '/3 tháng',
    durationDays: 90,
    highlightNote: 'Tiết kiệm 16% — Phù hợp lộ trình thay đổi hình thể 12 tuần',
    recommended: false,
  },
  {
    planCode: B2cPlanCode.YEARLY_599K,
    name: 'Gói 1 Năm',
    amountVnd: 599000,
    priceText: '599.000đ',
    periodLabel: '/năm',
    durationDays: 365,
    highlightNote: 'Tiết kiệm 37% — Duy trì kỷ luật bền bỉ cả năm & x2 FitPoints',
    recommended: false,
  },
];

export function getDailyFitPointsCap(): number {
  const parsed = Number(process.env.DAILY_FITPOINTS_CAP);
  if (Number.isFinite(parsed) && parsed > 0) {
    return Math.floor(parsed);
  }
  return DEFAULT_DAILY_FITPOINTS_CAP;
}

export function getEffectiveMembershipTier(
  tier: MembershipTier,
  expiresAt: Date | null | undefined,
  now: Date = new Date(),
): MembershipTier {
  if (tier === MembershipTier.FREE) {
    return MembershipTier.FREE;
  }
  if (expiresAt && expiresAt.getTime() <= now.getTime()) {
    return MembershipTier.FREE;
  }
  return tier;
}

export function getMembershipDaysRemaining(
  tier: MembershipTier,
  expiresAt: Date | null | undefined,
  now: Date = new Date(),
): number | null {
  const effective = getEffectiveMembershipTier(tier, expiresAt, now);
  if (effective === MembershipTier.FREE || !expiresAt) {
    return null;
  }
  const diffMs = expiresAt.getTime() - now.getTime();
  return Math.max(0, Math.ceil(diffMs / (24 * 60 * 60 * 1000)));
}

export function isMembershipExpiringSoon(
  tier: MembershipTier,
  expiresAt: Date | null | undefined,
  now: Date = new Date(),
): boolean {
  const days = getMembershipDaysRemaining(tier, expiresAt, now);
  return days !== null && days <= EXPIRING_SOON_DAYS;
}

export function getUnlockedBenefits(tier: MembershipTier): string[] {
  if (tier === MembershipTier.PREMIUM_B2B2C) {
    return [
      'Không giới hạn AI Pose phân tích 33 điểm khớp (MediaPipe Edge AI)',
      'Mở khóa toàn bộ lộ trình cá nhân hóa & 12 bài tập 4 nhóm cơ',
      'Dinh dưỡng theo hồ sơ Mifflin-St Jeor & nhập thực phẩm tính calo',
      'Nhân đôi (x2) tốc độ tích lũy FitPoints đổi quà Reward Hub',
    ];
  }
  if (tier === MembershipTier.PREMIUM_B2C) {
    return [
      'Không giới hạn AI Pose sửa tư thế thời gian thực (12 bài tập)',
      'Lộ trình cá nhân hóa & dinh dưỡng theo hồ sơ Mifflin-St Jeor',
      'Nhập thực phẩm tính calo & cảnh báo vượt ngưỡng hằng ngày',
      'Nhân đôi (x2) tốc độ tích lũy FitPoints mỗi ngày',
    ];
  }
  return [
    'Video hướng dẫn & lộ trình chung',
    `AI Pose tối đa ${FREE_AI_TURNS_DEFAULT} lượt miễn phí`,
  ];
}

export interface MifflinStJeorInput {
  heightCm: number;
  weightKg: number;
  age: number;
  gender: Gender;
  fitnessGoal: string;
}

export interface MifflinStJeorResult {
  bmi: number;
  bmr: number;
  tdee: number;
  targetKcal: number;
  targetProteinG: number;
}

export function calculateMifflinStJeor(
  input: MifflinStJeorInput,
): MifflinStJeorResult {
  const bmr =
    10 * input.weightKg +
    6.25 * input.heightCm -
    5 * input.age +
    (input.gender === Gender.MALE ? 5 : -161);
  const tdee = Math.round(bmr * 1.4);

  let delta = 150;
  if (input.fitnessGoal === 'Giảm mỡ') {
    delta = -400;
  } else if (input.fitnessGoal === 'Tăng cơ') {
    delta = 300;
  } else if (input.fitnessGoal === 'Giữ dáng') {
    delta = 0;
  }

  const targetKcal = Math.max(800, tdee + delta);
  const heightM = input.heightCm / 100;
  const bmi = Number((input.weightKg / (heightM * heightM)).toFixed(1));
  const targetProteinG = Math.round(input.weightKg * 1.8);

  return {
    bmi,
    bmr: Math.round(bmr),
    tdee,
    targetKcal,
    targetProteinG,
  };
}

export function getStartOfCurrentDay(now: Date = new Date()): Date {
  // Align daily cap & streak boundary to Asia/Ho_Chi_Minh (UTC+7)
  const utc7Ms = now.getTime() + 7 * 60 * 60 * 1000;
  const utc7Date = new Date(utc7Ms);
  utc7Date.setUTCHours(0, 0, 0, 0);
  return new Date(utc7Date.getTime() - 7 * 60 * 60 * 1000);
}

export function getCurrentDateKeyUtc7(now: Date = new Date()): string {
  const utc7Date = new Date(now.getTime() + 7 * 60 * 60 * 1000);
  const yyyy = utc7Date.getUTCFullYear();
  const mm = String(utc7Date.getUTCMonth() + 1).padStart(2, '0');
  const dd = String(utc7Date.getUTCDate()).padStart(2, '0');
  return `${yyyy}-${mm}-${dd}`;
}

export function getCurrentDateKey(now: Date = new Date()): string {
  return getCurrentDateKeyUtc7(now);
}

export function getSecondsUntilNextDay(now: Date = new Date()): number {
  const startOfToday = getStartOfCurrentDay(now);
  const nextMidnight = startOfToday.getTime() + 24 * 60 * 60 * 1000;
  return Math.max(60, Math.ceil((nextMidnight - now.getTime()) / 1000));
}
