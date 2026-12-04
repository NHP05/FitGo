'use client';

import { useState, type FormEvent } from 'react';
import {
  Check,
  CheckCircle2,
  Clock,
  Copy,
  Info,
  KeyRound,
  Plus,
} from 'lucide-react';
import { PARTNER_PLAN_OPTIONS } from '@/lib/api';
import { B2bMembershipCode } from '@/types/portal';

interface B2bCodePanelProps {
  codes: B2bMembershipCode[];
  lastCreatedCode: B2bMembershipCode | null;
  isCreating: boolean;
  onGenerateCode: (
    planName: string,
    durationDays: number,
    memberNote: string,
  ) => Promise<void>;
  onCopyCode: (code: string) => void;
}

const dateTimeFormatter = new Intl.DateTimeFormat('vi-VN', {
  day: '2-digit',
  month: '2-digit',
  year: 'numeric',
  hour: '2-digit',
  minute: '2-digit',
});

function formatTimestamp(iso: string | null): string {
  if (!iso) return '—';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return iso;
  return dateTimeFormatter.format(d);
}

export function B2bCodePanel({
  codes,
  lastCreatedCode,
  isCreating,
  onGenerateCode,
  onCopyCode,
}: B2bCodePanelProps) {
  const [selectedPlanLabel, setSelectedPlanLabel] = useState<string>(
    PARTNER_PLAN_OPTIONS[0].label,
  );
  const [memberNote, setMemberNote] = useState<string>('');
  const [copiedCode, setCopiedCode] = useState<string | null>(null);
  const [statusFilter, setStatusFilter] = useState<
    'all' | 'AVAILABLE' | 'ACTIVATED'
  >('all');

  const readyCount = codes.filter((c) => c.status === 'AVAILABLE').length;
  const activatedCount = codes.filter((c) => c.status === 'ACTIVATED').length;
  const filteredCodes =
    statusFilter === 'all'
      ? codes
      : codes.filter((c) => c.status === statusFilter);

  const handleSubmit = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    if (isCreating) return;
    const plan =
      PARTNER_PLAN_OPTIONS.find((p) => p.label === selectedPlanLabel) ??
      PARTNER_PLAN_OPTIONS[0];
    await onGenerateCode(plan.label, plan.durationDays, memberNote);
    setMemberNote('');
  };

  const handleCopy = (code: string) => {
    onCopyCode(code);
    setCopiedCode(code);
    setTimeout(() => {
      setCopiedCode((current) => (current === code ? null : current));
    }, 1800);
  };

  return (
    <section
      aria-labelledby="b2b-code-heading"
      className="lg:col-span-5 bg-white rounded-3xl p-6 border border-slate-200 shadow-sm space-y-4"
    >
      <div className="flex items-center gap-2.5">
        <div className="w-9 h-9 rounded-xl bg-emerald-50 text-emeraldFit flex items-center justify-center shrink-0">
          <KeyRound className="w-5 h-5" aria-hidden="true" />
        </div>
        <div>
          <h2
            id="b2b-code-heading"
            className="font-heading font-bold text-base text-navyFit"
          >
            Cấp mã Kích hoạt B2B2C
          </h2>
          <p className="text-xs text-slate-500">
            Phát hành mã thật lưu PostgreSQL cho hội viên tại quầy lễ tân
          </p>
        </div>
      </div>

      {/* Form tạo mã B2B2C */}
      <form onSubmit={(e) => void handleSubmit(e)} className="space-y-3 pt-1">
        <div>
          <label
            htmlFor="b2b-plan-select"
            className="block text-xs font-semibold text-navyFit mb-1"
          >
            Gói tài trợ của phòng gym
          </label>
          <select
            id="b2b-plan-select"
            name="planName"
            value={selectedPlanLabel}
            onChange={(e) => setSelectedPlanLabel(e.target.value)}
            className="w-full px-3.5 py-2.5 rounded-xl border border-slate-300 text-xs font-semibold bg-slateBg text-navyFit focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emeraldFit"
          >
            {PARTNER_PLAN_OPTIONS.map((plan) => (
              <option key={plan.label} value={plan.label}>
                {plan.label} ({plan.durationDays} ngày)
              </option>
            ))}
          </select>
        </div>

        <div>
          <label
            htmlFor="b2b-member-note"
            className="block text-xs font-semibold text-navyFit mb-1"
          >
            Tên hội viên / Ghi chú thẻ quầy
          </label>
          <input
            id="b2b-member-note"
            name="memberNote"
            type="text"
            autoComplete="off"
            value={memberNote}
            onChange={(e) => setMemberNote(e.target.value)}
            placeholder="VD: Nguyễn Văn A - Thẻ #109…"
            className="w-full px-3.5 py-2.5 rounded-xl border border-slate-300 text-xs text-navyFit placeholder:text-slate-400 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emeraldFit"
          />
        </div>

        <button
          type="submit"
          disabled={isCreating}
          className="btn-press w-full py-3 px-4 rounded-xl bg-emeraldFit hover:bg-emerald-600 disabled:opacity-60 disabled:cursor-not-allowed text-white font-heading font-bold text-xs shadow-sm inline-flex items-center justify-center gap-1.5 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-navyFit"
        >
          <Plus className="w-4 h-4" aria-hidden="true" />
          <span>
            {isCreating
              ? 'Đang phát hành mã…'
              : 'Tạo mã kích hoạt B2B2C mới'}
          </span>
        </button>
      </form>

      {/* Thông báo mã vừa tạo + nút Copy một chạm */}
      {lastCreatedCode && (
        <div
          role="status"
          aria-live="polite"
          className="p-3.5 rounded-2xl bg-emerald-50 border border-emeraldFit/40 flex items-center justify-between gap-3"
        >
          <div className="min-w-0">
            <div className="text-[11px] font-bold text-emerald-800">
              Đã lưu mã mới vào CSDL — sẵn sàng đưa hội viên nhập tại quầy
            </div>
            <div className="flex items-center gap-2 mt-0.5 flex-wrap">
              <code
                translate="no"
                className="font-mono font-extrabold text-sm text-navyFit tabular-nums"
              >
                {lastCreatedCode.code}
              </code>
              <span className="text-[11px] text-slate-600 truncate">
                {lastCreatedCode.note}
              </span>
            </div>
          </div>
          <button
            type="button"
            onClick={() => handleCopy(lastCreatedCode.code)}
            className="btn-press shrink-0 px-3 py-1.5 rounded-xl bg-navyFit hover:bg-slate-800 text-white text-xs font-semibold inline-flex items-center gap-1.5 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emeraldFit"
          >
            {copiedCode === lastCreatedCode.code ? (
              <>
                <Check
                  className="w-3.5 h-3.5 text-emeraldFit"
                  aria-hidden="true"
                />
                <span>Đã chép!</span>
              </>
            ) : (
              <>
                <Copy className="w-3.5 h-3.5" aria-hidden="true" />
                <span>Sao chép</span>
              </>
            )}
          </button>
        </div>
      )}

      {/* Phân tách rõ Sẵn sàng (Chưa dùng) vs Đã kích hoạt */}
      <div className="pt-3 border-t border-slate-100 space-y-3">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <span className="text-xs font-bold text-slate-500 uppercase tracking-wide">
            Danh sách mã B2B2C ({codes.length})
          </span>
          <div className="flex items-center gap-1 text-[11px]">
            <button
              type="button"
              onClick={() => setStatusFilter('all')}
              className={`px-2.5 py-1 rounded-lg font-semibold ${
                statusFilter === 'all'
                  ? 'bg-navyFit text-white'
                  : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
              }`}
            >
              Tất cả
            </button>
            <button
              type="button"
              onClick={() => setStatusFilter('AVAILABLE')}
              className={`px-2.5 py-1 rounded-lg font-semibold ${
                statusFilter === 'AVAILABLE'
                  ? 'bg-orangeFit text-white'
                  : 'bg-orange-50 text-orange-700 hover:bg-orange-100'
              }`}
            >
              Sẵn sàng ({readyCount})
            </button>
            <button
              type="button"
              onClick={() => setStatusFilter('ACTIVATED')}
              className={`px-2.5 py-1 rounded-lg font-semibold ${
                statusFilter === 'ACTIVATED'
                  ? 'bg-emeraldFit text-white'
                  : 'bg-emerald-50 text-emerald-700 hover:bg-emerald-100'
              }`}
            >
              Đã kích hoạt ({activatedCount})
            </button>
          </div>
        </div>

        <div className="space-y-2 max-h-80 overflow-y-auto pr-1">
          {filteredCodes.length === 0 ? (
            <div className="p-4 rounded-2xl bg-slateBg border border-slate-200 text-center text-xs text-slate-500">
              Không có mã kích hoạt nào trong bộ lọc hiện tại.
            </div>
          ) : (
            filteredCodes.map((item) => {
              const isAvailable = item.status === 'AVAILABLE';
              const isActivated = item.status === 'ACTIVATED';
              const isCopied = copiedCode === item.code;
              return (
                <div
                  key={item.id}
                  className="p-3 rounded-2xl bg-slateBg border border-slate-200 flex items-center justify-between gap-2"
                >
                  <div className="min-w-0">
                    <div className="flex items-center gap-2 flex-wrap">
                      <code
                        translate="no"
                        className="font-mono font-bold text-xs text-navyFit tabular-nums"
                      >
                        {item.code}
                      </code>
                      {isAvailable ? (
                        <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full bg-orange-100 text-orange-800 font-bold text-[10px]">
                          <Clock className="w-3 h-3" aria-hidden="true" />
                          Sẵn sàng (Chưa dùng)
                        </span>
                      ) : isActivated ? (
                        <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full bg-emerald-100 text-emerald-800 font-bold text-[10px]">
                          <CheckCircle2 className="w-3 h-3" aria-hidden="true" />
                          Đã kích hoạt
                        </span>
                      ) : (
                        <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full bg-slate-200 text-slate-700 font-bold text-[10px]">
                          {item.status}
                        </span>
                      )}
                    </div>
                    <p className="text-[11px] text-slate-600 mt-0.5 truncate">
                      {item.note || item.planName} • {formatTimestamp(item.createdAt)}
                    </p>
                    {isActivated && item.activatedBy && (
                      <p className="text-[11px] font-semibold text-emerald-700 mt-0.5 truncate">
                        Hội viên: {item.activatedBy.fullName} (
                        {formatTimestamp(item.activatedAt)})
                      </p>
                    )}
                  </div>

                  <button
                    type="button"
                    onClick={() => handleCopy(item.code)}
                    aria-label={`Sao chép mã ${item.code}`}
                    className="btn-press shrink-0 px-2.5 py-1.5 rounded-lg bg-white hover:bg-slate-100 border border-slate-300 text-[11px] font-semibold text-navyFit inline-flex items-center gap-1 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emeraldFit"
                  >
                    {isCopied ? (
                      <>
                        <Check
                          className="w-3.5 h-3.5 text-emerald-700"
                          aria-hidden="true"
                        />
                        <span className="text-emerald-700">Đã chép!</span>
                      </>
                    ) : (
                      <>
                        <Copy
                          className="w-3.5 h-3.5 text-slate-500"
                          aria-hidden="true"
                        />
                        <span>Sao chép</span>
                      </>
                    )}
                  </button>
                </div>
              );
            })
          )}
        </div>

        <div className="p-3 rounded-xl bg-slate-50 border border-slate-200 flex items-start gap-2 text-[11px] text-slate-600">
          <Info
            className="w-4 h-4 text-navyFit shrink-0 mt-0.5"
            aria-hidden="true"
          />
          <span>
            <strong>Đồng bộ chéo thời gian thực:</strong> Khi hội viên nhập mã trên Mobile App, trạng thái sẽ tự cập nhật sang <strong>Đã kích hoạt</strong> kèm tên hội viên.
          </span>
        </div>
      </div>
    </section>
  );
}
