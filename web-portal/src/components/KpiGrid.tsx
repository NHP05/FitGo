'use client';

import { TicketCheck, TrendingUp, Users, Wallet } from 'lucide-react';

interface KpiGridProps {
  activatedMembers: number;
  totalQuota: number;
  retentionRate: number;
  voucherRedeemCount: number;
  commissionRevenueVnd: number;
}

const currencyFormatter = new Intl.NumberFormat('vi-VN');

export function KpiGrid({
  activatedMembers,
  totalQuota,
  retentionRate,
  voucherRedeemCount,
  commissionRevenueVnd,
}: KpiGridProps) {
  return (
    <section aria-label="Chỉ số hiệu quả đối tác B2B" className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
      <div className="bg-white p-5 rounded-2xl border border-slate-200 shadow-sm">
        <div className="flex items-center justify-between text-slate-500 text-xs font-semibold">
          <span>Hội viên kích hoạt B2B2C</span>
          <Users className="w-4 h-4 text-emeraldFit" aria-hidden="true" />
        </div>
        <div className="font-heading font-extrabold text-2xl text-navyFit mt-2 tabular-nums">
          {currencyFormatter.format(activatedMembers)} / {currencyFormatter.format(totalQuota)}
        </div>
        <div className="text-xs text-emeraldFit font-semibold mt-1">
          +14,2% so với tháng trước
        </div>
      </div>

      <div className="bg-white p-5 rounded-2xl border border-slate-200 shadow-sm">
        <div className="flex items-center justify-between text-slate-500 text-xs font-semibold">
          <span>Tỷ lệ duy trì (Retention)</span>
          <TrendingUp className="w-4 h-4 text-emeraldFit" aria-hidden="true" />
        </div>
        <div className="font-heading font-extrabold text-2xl text-navyFit mt-2 tabular-nums">
          {retentionRate.toFixed(1).replace('.', ',')}%
        </div>
        <div className="text-xs text-slate-500 mt-1">
          Tăng +23% nhờ AI Pose &amp; Daily Streak
        </div>
      </div>

      <div className="bg-white p-5 rounded-2xl border border-slate-200 shadow-sm">
        <div className="flex items-center justify-between text-slate-500 text-xs font-semibold">
          <span>Lượt đổi E-Voucher B2B</span>
          <TicketCheck className="w-4 h-4 text-orangeFit" aria-hidden="true" />
        </div>
        <div className="font-heading font-extrabold text-2xl text-navyFit mt-2 tabular-nums">
          {currencyFormatter.format(voucherRedeemCount)}
        </div>
        <div className="text-xs text-orangeFit font-semibold mt-1">
          Đồng bộ qua Reward Hub &amp; FitPoints
        </div>
      </div>

      <div className="bg-white p-5 rounded-2xl border border-slate-200 shadow-sm">
        <div className="flex items-center justify-between text-slate-500 text-xs font-semibold">
          <span>Doanh thu hoa hồng B2B</span>
          <Wallet className="w-4 h-4 text-emeraldFit" aria-hidden="true" />
        </div>
        <div className="font-heading font-extrabold text-2xl text-navyFit mt-2 tabular-nums">
          {currencyFormatter.format(commissionRevenueVnd)}đ
        </div>
        <div className="text-xs text-slate-500 mt-1">
          Phí gói Gym B2B2C + Affiliate E-Voucher
        </div>
      </div>
    </section>
  );
}
