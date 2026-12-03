'use client';

import { useState } from 'react';
import { Receipt } from 'lucide-react';
import { VoucherCategory, VoucherRedemptionRecord } from '@/types/portal';

interface VoucherReconciliationTableProps {
  redemptions: VoucherRedemptionRecord[];
}

const CATEGORIES: readonly ('Tất cả' | VoucherCategory)[] = [
  'Tất cả',
  'F&B',
  'Dinh dưỡng & Siêu thị',
  'Đồ tập thể thao',
];

const numberFormatter = new Intl.NumberFormat('vi-VN');

export function VoucherReconciliationTable({
  redemptions,
}: VoucherReconciliationTableProps) {
  const [selectedCategory, setSelectedCategory] = useState<'Tất cả' | VoucherCategory>('Tất cả');

  const filtered =
    selectedCategory === 'Tất cả'
      ? redemptions
      : redemptions.filter((r) => r.category === selectedCategory);

  return (
    <section
      aria-labelledby="voucher-reconcile-heading"
      className="lg:col-span-7 bg-white rounded-3xl p-6 border border-slate-200 shadow-sm space-y-4"
    >
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="flex items-center gap-2.5">
          <div className="w-9 h-9 rounded-xl bg-orange-50 text-orangeFit flex items-center justify-center shrink-0">
            <Receipt className="w-5 h-5" aria-hidden="true" />
          </div>
          <div>
            <h2
              id="voucher-reconcile-heading"
              className="font-heading font-bold text-base text-navyFit"
            >
              Đối soát E-Voucher Thời gian thực (3 Nhóm đối tác)
            </h2>
            <p className="text-xs text-slate-500">
              Bao gồm đủ đối tác SV2 &amp; SV4: Phúc Long, Jollibee, Lotteria, FreshBowl, WheyStore, Co.opmart, WinMart, Coolmate
            </p>
          </div>
        </div>
        <span className="px-2.5 py-1 rounded-full bg-emerald-50 text-emeraldFit text-xs font-bold">
          Đơn vị: FitPoints
        </span>
      </div>

      {/* Category Filters */}
      <div className="flex flex-wrap items-center gap-1.5" role="tablist" aria-label="Lọc nhóm đối tác E-Voucher">
        {CATEGORIES.map((category) => {
          const active = selectedCategory === category;
          return (
            <button
              key={category}
              type="button"
              role="tab"
              aria-selected={active}
              onClick={() => setSelectedCategory(category)}
              className={`btn-press px-3 py-1.5 rounded-xl text-xs font-semibold focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emeraldFit ${
                active
                  ? 'bg-navyFit text-white'
                  : 'bg-slateBg text-slate-600 hover:bg-slate-200'
              }`}
            >
              {category}
            </button>
          );
        })}
      </div>

      <div className="overflow-x-auto">
        <table className="w-full text-left border-collapse text-xs">
          <thead>
            <tr className="border-b border-slate-200 text-slate-500 uppercase text-[10px] tracking-wider">
              <th className="py-2.5 px-3">Mã E-Voucher</th>
              <th className="py-2.5 px-3">Hội viên</th>
              <th className="py-2.5 px-3">Đối tác &amp; Nhóm</th>
              <th className="py-2.5 px-3">Ưu đãi</th>
              <th className="py-2.5 px-3 text-right">FitPoints</th>
              <th className="py-2.5 px-3">Trạng thái</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-100">
            {filtered.map((row) => (
              <tr key={row.id} className="hover:bg-slate-50/80">
                <td className="py-3 px-3 font-mono font-bold text-navyFit tabular-nums">
                  <span translate="no">{row.voucherCode}</span>
                </td>
                <td className="py-3 px-3 font-medium text-navyFit">
                  <div>{row.memberName}</div>
                  <div className="text-[10px] text-slate-400">{row.redeemedAt}</div>
                </td>
                <td className="py-3 px-3">
                  <div className="font-bold text-navyFit" translate="no">
                    {row.brand}
                  </div>
                  <div className="text-[10px] text-slate-500">{row.category}</div>
                </td>
                <td className="py-3 px-3 text-slateText">{row.offerTitle}</td>
                <td className="py-3 px-3 font-bold text-orangeFit text-right tabular-nums whitespace-nowrap">
                  -{numberFormatter.format(row.pointsSpent)} FitPoints
                </td>
                <td className="py-3 px-3 whitespace-nowrap">
                  {row.status === 'Đã xác thực' ? (
                    <span className="px-2 py-0.5 rounded-full bg-emerald-100 text-emerald-800 font-bold text-[10px]">
                      Đã xác thực
                    </span>
                  ) : (
                    <span className="px-2 py-0.5 rounded-full bg-orange-100 text-orange-800 font-bold text-[10px]">
                      Chờ dùng tại quầy
                    </span>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </section>
  );
}
