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
import { B2B_PLANS } from '@/data/seed';
import { B2bMembershipCode } from '@/types/portal';

interface B2bCodePanelProps {
  codes: B2bMembershipCode[];
  lastCreatedCode: B2bMembershipCode | null;
  onGenerateCode: (planName: string, memberNote: string) => void;
  onCopyCode: (code: string) => void;
  onSimulateActivate: (id: string) => void;
}

export function B2bCodePanel({
  codes,
  lastCreatedCode,
  onGenerateCode,
  onCopyCode,
  onSimulateActivate,
}: B2bCodePanelProps) {
  const [selectedPlan, setSelectedPlan] = useState<string>(B2B_PLANS[0]);
  const [memberNote, setMemberNote] = useState<string>('');
  const [copiedCode, setCopiedCode] = useState<string | null>(null);
  const [statusFilter, setStatusFilter] = useState<'all' | 'ready' | 'activated'>('all');

  const readyCount = codes.filter((c) => c.status === 'ready').length;
  const activatedCount = codes.filter((c) => c.status === 'activated').length;
  const filteredCodes =
    statusFilter === 'all'
      ? codes
      : codes.filter((c) => c.status === statusFilter);

  const handleSubmit = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    onGenerateCode(selectedPlan, memberNote);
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
          <h2 id="b2b-code-heading" className="font-heading font-bold text-base text-navyFit">
            Cấp mã Kích hoạt B2B2C
          </h2>
          <p className="text-xs text-slate-500">
            Tạo nhanh mã FitGo Premium cho hội viên tại quầy lễ tân
          </p>
        </div>
      </div>

      {/* Form tạo mã B2B2C */}
      <form onSubmit={handleSubmit} className="space-y-3 pt-1">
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
            value={selectedPlan}
            onChange={(e) => setSelectedPlan(e.target.value)}
            className="w-full px-3.5 py-2.5 rounded-xl border border-slate-300 text-xs font-semibold bg-slateBg text-navyFit focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emeraldFit"
          >
            {B2B_PLANS.map((plan) => (
              <option key={plan} value={plan}>
                {plan}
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
          className="btn-press w-full py-3 px-4 rounded-xl bg-emeraldFit hover:bg-emerald-600 text-white font-heading font-bold text-xs shadow-sm inline-flex items-center justify-center gap-1.5 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-navyFit"
        >
          <Plus className="w-4 h-4" aria-hidden="true" />
          <span>Tạo mã kích hoạt B2B2C mới</span>
        </button>
      </form>

      {/* T5: Thông báo mã vừa tạo + nút Copy một chạm */}
      {lastCreatedCode && (
        <div
          role="status"
          aria-live="polite"
          className="p-3.5 rounded-2xl bg-emerald-50 border border-emeraldFit/40 flex items-center justify-between gap-3"
        >
          <div className="min-w-0">
            <div className="text-[11px] font-bold text-emerald-800">
              Đã tạo mã mới — sẵn sàng đưa hội viên nhập tại quầy
            </div>
            <div className="flex items-center gap-2 mt-0.5 flex-wrap">
              <code
                translate="no"
                className="font-mono font-extrabold text-sm text-navyFit tabular-nums"
              >
                {lastCreatedCode.code}
              </code>
              <span className="text-[11px] text-slate-600 truncate">
                {lastCreatedCode.memberNote}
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
                <Check className="w-3.5 h-3.5 text-emeraldFit" aria-hidden="true" />
                <span>Đã sao chép</span>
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

      {/* T5: Phân tách rõ Sẵn sàng (Chưa dùng) vs Đã kích hoạt (Đồng bộ từ API) */}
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
              onClick={() => setStatusFilter('ready')}
              className={`px-2.5 py-1 rounded-lg font-semibold ${
                statusFilter === 'ready'
                  ? 'bg-orangeFit text-white'
                  : 'bg-orange-50 text-orange-700 hover:bg-orange-100'
              }`}
            >
              Sẵn sàng ({readyCount})
            </button>
            <button
              type="button"
              onClick={() => setStatusFilter('activated')}
              className={`px-2.5 py-1 rounded-lg font-semibold ${
                statusFilter === 'activated'
                  ? 'bg-emeraldFit text-white'
                  : 'bg-emerald-50 text-emerald-700 hover:bg-emerald-100'
              }`}
            >
              Đã kích hoạt ({activatedCount})
            </button>
          </div>
        </div>

        <div className="space-y-2 max-h-72 overflow-y-auto pr-1">
          {filteredCodes.map((item) => {
            const isReady = item.status === 'ready';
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
                    {isReady ? (
                      <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full bg-orange-100 text-orange-800 font-bold text-[10px]">
                        <Clock className="w-3 h-3" aria-hidden="true" />
                        Sẵn sàng (Chưa dùng)
                      </span>
                    ) : (
                      <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full bg-emerald-100 text-emerald-800 font-bold text-[10px]">
                        <CheckCircle2 className="w-3 h-3" aria-hidden="true" />
                        Đã kích hoạt (Đồng bộ từ API)
                      </span>
                    )}
                  </div>
                  <p className="text-[11px] text-slate-600 mt-0.5 truncate">
                    {item.memberNote} • {item.createdAt}
                  </p>
                </div>

                <div className="flex items-center gap-1.5 shrink-0">
                  {isReady && (
                    <button
                      type="button"
                      onClick={() => onSimulateActivate(item.id)}
                      title="Mô phỏng hội viên vừa kích hoạt mã này trên Mobile App"
                      className="btn-press px-2 py-1.5 rounded-lg bg-white hover:bg-emerald-50 border border-slate-300 text-[11px] font-semibold text-navyFit focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emeraldFit"
                    >
                      Đánh dấu đã dùng
                    </button>
                  )}
                  <button
                    type="button"
                    onClick={() => handleCopy(item.code)}
                    aria-label={`Sao chép mã ${item.code}`}
                    className="btn-press px-2.5 py-1.5 rounded-lg bg-white hover:bg-slate-100 border border-slate-300 text-[11px] font-semibold text-navyFit inline-flex items-center gap-1 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emeraldFit"
                  >
                    {isCopied ? (
                      <>
                        <Check className="w-3.5 h-3.5 text-emeraldFit" aria-hidden="true" />
                        <span className="text-emeraldFit">Đã chép</span>
                      </>
                    ) : (
                      <>
                        <Copy className="w-3.5 h-3.5 text-slate-500" aria-hidden="true" />
                        <span>Sao chép</span>
                      </>
                    )}
                  </button>
                </div>
              </div>
            );
          })}
        </div>

        {/* Phase 2 transparency note (SV3 T5) */}
        <div className="p-3 rounded-xl bg-slate-50 border border-slate-200 flex items-start gap-2 text-[11px] text-slate-600">
          <Info className="w-4 h-4 text-navyFit shrink-0 mt-0.5" aria-hidden="true" />
          <span>
            <strong>Phạm vi MVP (CV08–CV11):</strong> Cổng hỗ trợ cấp &amp; đối soát mã B2B2C. Tính năng CRM tự động nhắc gia hạn gói tập thuộc Giai đoạn 2.
          </span>
        </div>
      </div>
    </section>
  );
}
