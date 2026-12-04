'use client';

import { TicketCheck, TrendingUp, Users, Wallet } from 'lucide-react';
import { PortalKpis } from '@/types/portal';

interface KpiGridProps {
  kpis: PortalKpis;
}

const numberFormatter = new Intl.NumberFormat('vi-VN');

export function KpiGrid({ kpis }: KpiGridProps) {
  return (
    <section
      aria-label="Chỉ số hiệu quả đối tác B2B"
      className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4"
    >
      <div className="bg-white p-5 rounded-2xl border border-slate-200 shadow-sm transition-shadow duration-150 hover:shadow-md">
        <div className="flex items-center justify-between text-slate-500 text-xs font-semibold">
          <span>Mã B2B2C đã kích hoạt</span>
          <Users className="w-4 h-4 text-emeraldFit" aria-hidden="true" />
        </div>
        <div className="font-heading font-extrabold text-2xl text-navyFit mt-2 tabular-nums">
          {numberFormatter.format(kpis.activatedMembersCount)} /{' '}
          {numberFormatter.format(kpis.totalCodesCount)}
        </div>
        <div className="text-xs text-emerald-700 font-semibold mt-1 tabular-nums">
          Tỷ lệ kích hoạt: {kpis.activationRate.toFixed(1).replace('.', ',')}% •{' '}
          {kpis.availableCodesCount} mã sẵn sàng
        </div>
      </div>

      <div className="bg-white p-5 rounded-2xl border border-slate-200 shadow-sm transition-shadow duration-150 hover:shadow-md">
        <div className="flex items-center justify-between text-slate-500 text-xs font-semibold">
          <span>Tỷ lệ duy trì (Retention)</span>
          <TrendingUp className="w-4 h-4 text-emeraldFit" aria-hidden="true" />
        </div>
        <div className="font-heading font-extrabold text-2xl text-navyFit mt-2 tabular-nums">
          {kpis.retentionRate.toFixed(1).replace('.', ',')}%
        </div>
        <div className="text-xs text-slate-500 mt-1 tabular-nums">
          {numberFormatter.format(kpis.gymMembersCount)} hội viên tại phòng gym (hạn mức{' '}
          {numberFormatter.format(kpis.totalQuota)})
        </div>
      </div>

      <div className="bg-white p-5 rounded-2xl border border-slate-200 shadow-sm transition-shadow duration-150 hover:shadow-md">
        <div className="flex items-center justify-between text-slate-500 text-xs font-semibold">
          <span>Lượt đổi E-Voucher B2B</span>
          <TicketCheck className="w-4 h-4 text-orangeFit" aria-hidden="true" />
        </div>
        <div className="font-heading font-extrabold text-2xl text-navyFit mt-2 tabular-nums">
          {numberFormatter.format(kpis.voucherRedemptionsCount)}
        </div>
        <div className="text-xs text-orange-700 font-semibold mt-1 tabular-nums">
          Tổng {numberFormatter.format(kpis.totalFitPointsRedeemed)} FitPoints đã đổi
        </div>
      </div>

      <div className="bg-white p-5 rounded-2xl border border-slate-200 shadow-sm transition-shadow duration-150 hover:shadow-md">
        <div className="flex items-center justify-between text-slate-500 text-xs font-semibold">
          <span>Doanh thu ước tính B2B</span>
          <Wallet className="w-4 h-4 text-emeraldFit" aria-hidden="true" />
        </div>
        <div className="font-heading font-extrabold text-2xl text-navyFit mt-2 tabular-nums">
          {numberFormatter.format(kpis.estimatedCommissionVnd)}đ
        </div>
        <div className="text-xs text-slate-500 mt-1">
          Phí hợp tác Gym + Hoa hồng E-Voucher
        </div>
      </div>
    </section>
  );
}
