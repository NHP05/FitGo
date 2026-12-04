import { B2bMembershipCode, VoucherRedemptionRecord } from '@/types/portal';

export const FALLBACK_CODES: readonly B2bMembershipCode[] = [
  {
    id: 'seed-code-1',
    code: 'FITGOGYM26',
    planName: 'Gói Hội Viên 3 Tháng (FitGo Premium B2B2C)',
    durationDays: 90,
    bonusFitPoints: 100,
    note: 'Mã khai trương thí điểm tại quầy lễ tân FitGym Q.10',
    status: 'AVAILABLE',
    createdAt: '2026-12-04T08:15:00.000Z',
    activatedAt: null,
    activatedBy: null,
  },
  {
    id: 'seed-code-2',
    code: 'FITGO-Q10-001',
    planName: 'Gói Hội Viên 3 Tháng (FitGo Premium B2B2C)',
    durationDays: 90,
    bonusFitPoints: 100,
    note: 'Trần Bảo Ngọc - Thẻ hội viên #042',
    status: 'ACTIVATED',
    createdAt: '2026-12-02T10:00:00.000Z',
    activatedAt: '2026-12-02T14:20:00.000Z',
    activatedBy: {
      id: 'seed-user-member-ngoc',
      fullName: 'Trần Bảo Ngọc',
      email: 'ngoc.tran@fitgo.vn',
    },
  },
];

export const FALLBACK_REDEMPTIONS: readonly VoucherRedemptionRecord[] = [
  {
    id: 'seed-red-1',
    redemptionCode: 'FG-PL-8801A2',
    qrPayload: 'FITGO:VOUCHER:FG-PL-8801A2',
    costFitPoints: 400,
    status: 'USED',
    redeemedAt: '2026-12-02T09:30:00.000Z',
    usedAt: '2026-12-03T10:00:00.000Z',
    user: {
      id: 'seed-user-member-ngoc',
      fullName: 'Trần Bảo Ngọc',
      email: 'ngoc.tran@fitgo.vn',
    },
    voucher: {
      id: 'v-phuclong',
      code: 'v-phuclong',
      category: 'F_AND_B',
      partnerName: 'Phúc Long',
      title: 'Giảm 30.000đ trà/cà phê',
      discountLabel: 'Giảm 30.000đ',
    },
  },
];
