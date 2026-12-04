export type UserRole = 'MEMBER' | 'GYM_PARTNER' | 'ADMIN';

export type MembershipCodeStatusApi =
  | 'AVAILABLE'
  | 'ACTIVATED'
  | 'EXPIRED'
  | 'REVOKED';

export type VoucherCategoryApi = 'F_AND_B' | 'NUTRITION_MART' | 'APPAREL';

export type VoucherCategoryLabel =
  | 'F&B'
  | 'Dinh dưỡng & Siêu thị'
  | 'Đồ tập thể thao';

export interface PartnerPlanOption {
  label: string;
  durationDays: number;
}

export interface PortalUser {
  id: string;
  email: string;
  fullName: string;
  role: UserRole;
}

export interface PortalSession {
  accessToken: string;
  user: PortalUser;
}

export interface GymPartnerSummary {
  id: string;
  name: string;
  district: string;
  address: string;
  partnerTier: string;
  memberQuota: number;
}

export interface PortalKpis {
  activatedMembersCount: number;
  gymMembersCount: number;
  totalQuota: number;
  totalCodesCount: number;
  availableCodesCount: number;
  activationRate: number;
  retentionRate: number;
  voucherRedemptionsCount: number;
  totalFitPointsRedeemed: number;
  estimatedCommissionVnd: number;
}

export interface PortalDashboardData {
  gymPartner: GymPartnerSummary;
  kpis: PortalKpis;
}

export interface B2bMembershipCode {
  id: string;
  code: string;
  planName: string;
  durationDays: number;
  bonusFitPoints: number;
  status: MembershipCodeStatusApi;
  note: string | null;
  createdAt: string;
  activatedAt: string | null;
  activatedBy?: {
    id: string;
    fullName: string;
    email: string;
  } | null;
}

export interface VoucherRedemptionRecord {
  id: string;
  redemptionCode: string;
  qrPayload: string;
  costFitPoints: number;
  status: 'ISSUED' | 'USED' | 'EXPIRED';
  redeemedAt: string;
  usedAt: string | null;
  user: {
    id: string;
    fullName: string;
    email: string;
  };
  voucher: {
    id: string;
    code: string;
    category: VoucherCategoryApi;
    partnerName: string;
    title: string;
    discountLabel: string | null;
  };
}

export interface ApiHealthState {
  online: boolean;
  dbStatus: string;
  redisStatus: string;
  checkedAt: string;
}

export interface ToastItem {
  id: string;
  title: string;
  message: string;
  tone: 'success' | 'warning' | 'info';
}

export function formatVoucherCategoryLabel(
  category: VoucherCategoryApi,
): VoucherCategoryLabel {
  switch (category) {
    case 'F_AND_B':
      return 'F&B';
    case 'NUTRITION_MART':
      return 'Dinh dưỡng & Siêu thị';
    case 'APPAREL':
      return 'Đồ tập thể thao';
  }
}
