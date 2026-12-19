'use client';

import { useState } from 'react';
import { CheckCircle2, Receipt } from 'lucide-react';
import {
  formatVoucherCategoryLabel,
  VoucherCategoryApi,
  VoucherRedemptionRecord,
} from '@/types/portal';

interface VoucherReconciliationTableProps {
  redemptions: VoucherRedemptionRecord[];
  confirmingCode: string | null;
  onMarkUsed: (redemptionCode: string) => void;
}

const CATEGORY_TABS: ReadonlyArray<{
  key: 'ALL' | VoucherCategoryApi;
  label: string;
}> = [
  { key: 'ALL', label: 'Tất cả' },
  { key: 'F_AND_B', label: 'F&B' },
  { key: 'NUTRITION_MART', label: 'Dinh dưỡng & Siêu thị' },
  { key: 'APPAREL', label: 'Đồ tập thể thao' },
];

const numberFormatter = new Intl.NumberFormat('vi-VN');
const dateTimeFormatter = new Intl.DateTimeFormat('vi-VN', {
  day: '2-digit',
  month: '2-digit',
  year: 'numeric',
  hour: '2-digit',
  minute: '2-digit',
});

function formatTimestamp(iso: string): string {
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return iso;
  return dateTimeFormatter.format(d);
}

export function VoucherReconciliationTable({
  redemptions,
  confirmingCode,
  onMarkUsed,
}: VoucherReconciliationTableProps) {
  const [selectedCategory, setSelectedCategory] = useState<
    'ALL' | VoucherCategoryApi
  >('ALL');

  const filtered =
    selectedCategory === 'ALL'
      ? redemptions
      : redemptions.filter((r) => r.voucher.category === selectedCategory);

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
              Đối soát E-Voucher Thời gian thực ({filtered.length})
            </h2>
            <p className="text-xs text-slate-500">
              Đối tác: Phúc Long, Jollibee, Lotteria, FreshBowl Healthy, WheyStore VN, Co.opmart, WinMart, Coolmate Active
            </p>
          </div>
        </div>
        <div className="flex items-center gap-2">
          <span className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full bg-emerald-50 text-emerald-700 text-xs font-bold">
            <span className="w-2 h-2 rounded-full bg-emeraldFit animate-pulse" aria-hidden="true" />
            Live Sync
          </span>
          <span className="px-2.5 py-1 rounded-full bg-slate-100 text-navyFit text-xs font-bold">
            Đơn vị: FitPoints
          </span>
        </div>
      </div>

      {/* Category Filters */}
      <div
        className="flex flex-wrap items-center gap-1.5"
        role="tablist"
        aria-label="Lọc nhóm đối tác E-Voucher"
      >
        {CATEGORY_TABS.map((tab) => {
          const active = selectedCategory === tab.key;
          return (
            <button
              key={tab.key}
              type="button"
              role="tab"
              aria-selected={active}
              onClick={() => setSelectedCategory(tab.key)}
              className={`btn-press px-3 py-1.5 rounded-xl text-xs font-semibold focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emeraldFit ${
                active
                  ? 'bg-navyFit text-white'
                  : 'bg-slateBg text-slate-600 hover:bg-slate-200'
              }`}
            >
              {tab.label}
            </button>
          );
        })}
      </div>

      <div className="overflow-x-auto">
        <table className="w-full text-left border-collapse text-xs">
          <thead>
            <tr className="border-b border-slate-200 text-slate-500 uppercase text-[10px] tracking-wider">
              <th className="py-2.5 px-3">Mã E-Voucher</th>
              <th className="py-2.5 px-3">Hội viên &amp; Giờ đổi</th>
              <th className="py-2.5 px-3">Đối tác &amp; Nhóm</th>
              <th className="py-2.5 px-3">Ưu đãi</th>
              <th className="py-2.5 px-3 text-right">FitPoints</th>
              <th className="py-2.5 px-3">Trạng thái &amp; Đối soát</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-100">
            {filtered.length === 0 ? (
              <tr>
                <td
                  colSpan={6}
                  className="py-6 px-3 text-center text-xs text-slate-500"
                >
                  Chưa có giao dịch đổi E-Voucher nào thuộc nhóm này.
                </td>
              </tr>
            ) : (
              filtered.map((row) => (
                <tr key={row.id} className="hover:bg-slate-50/80">
                  <td className="py-3 px-3 font-mono font-bold text-navyFit tabular-nums whitespace-nowrap">
                    <span translate="no">{row.redemptionCode}</span>
                  </td>
                  <td className="py-3 px-3 font-medium text-navyFit">
                    <div>{row.user.fullName}</div>
                    <div className="text-[10px] text-slate-500 tabular-nums">
                      {formatTimestamp(row.redeemedAt)}
                    </div>
                  </td>
                  <td className="py-3 px-3">
                    <div className="font-bold text-navyFit" translate="no">
                      {row.voucher.partnerName}
                    </div>
                    <div className="text-[10px] text-slate-500">
                      {formatVoucherCategoryLabel(row.voucher.category)}
                    </div>
                  </td>
                  <td className="py-3 px-3 text-slateText">
                    {row.voucher.title}
                  </td>
                  <td className="py-3 px-3 font-bold text-orange-700 text-right tabular-nums whitespace-nowrap">
                    -{numberFormatter.format(row.costFitPoints)} FitPoints
                  </td>
                  <td className="py-3 px-3 whitespace-nowrap">
                    {row.status === 'USED' ? (
                      <div className="space-y-0.5">
                        <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full bg-emerald-100 text-emerald-800 font-bold text-[10px]">
                          <CheckCircle2 className="w-3 h-3" aria-hidden="true" />
                          Đã sử dụng (USED)
                        </span>
                        {row.usedAt && (
                          <div className="text-[10px] text-slate-500 tabular-nums">
                            {formatTimestamp(row.usedAt)}
                          </div>
                        )}
                      </div>
                    ) : row.status === 'EXPIRED' ? (
                      <span className="px-2 py-0.5 rounded-full bg-slate-200 text-slate-700 font-bold text-[10px]">
                        Hết hạn (EXPIRED)
                      </span>
                    ) : (
                      <div className="flex flex-col items-start gap-1.5">
                        <span className="px-2 py-0.5 rounded-full bg-orange-100 text-orange-800 font-bold text-[10px]">
                          Đã phát hành (ISSUED)
                        </span>
                        <button
                          type="button"
                          disabled={confirmingCode === row.redemptionCode}
                          onClick={() => onMarkUsed(row.redemptionCode)}
                          className="btn-press inline-flex items-center gap-1 px-2.5 py-1 rounded-lg bg-emeraldFit text-white hover:bg-emerald-600 disabled:opacity-60 font-bold text-[10.5px] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-navyFit"
                        >
                          <CheckCircle2 className="w-3 h-3" aria-hidden="true" />
                          <span>
                            {confirmingCode === row.redemptionCode
                              ? 'Đang xác nhận…'
                              : 'Xác nhận đã dùng'}
                          </span>
                        </button>
                      </div>
                    )}
                  </td>
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>
    </section>
  );
}
