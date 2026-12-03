export type VoucherCategory =
  | 'F&B'
  | 'Dinh dưỡng & Siêu thị'
  | 'Đồ tập thể thao';

export type CodeStatus = 'ready' | 'activated';

export interface B2bMembershipCode {
  id: string;
  code: string;
  planName: string;
  memberNote: string;
  status: CodeStatus;
  createdAt: string;
  activatedBy?: string;
}

export interface VoucherRedemptionRecord {
  id: string;
  voucherCode: string;
  memberName: string;
  brand: string;
  category: VoucherCategory;
  offerTitle: string;
  pointsSpent: number;
  status: 'Đã xác thực' | 'Chờ sử dụng tại quầy';
  redeemedAt: string;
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
