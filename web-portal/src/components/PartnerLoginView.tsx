'use client';

import { useState, type FormEvent } from 'react';
import {
  Activity,
  AlertTriangle,
  Building2,
  KeyRound,
  Layers,
  Lock,
  Mail,
  ShieldAlert,
  Sparkles,
} from 'lucide-react';
import { FitGoBrandMark } from '@/components/FitGoBrandMark';
import { ApiHealthState } from '@/types/portal';

interface PartnerLoginViewProps {
  apiHealth: ApiHealthState;
  isSubmitting: boolean;
  isWireframe: boolean;
  errorMessage: string | null;
  onSubmitLogin: (email: string, password: string) => Promise<void>;
  onQuickDemoLogin: () => Promise<void>;
  onRefreshHealth: () => void;
  onToggleWireframe: () => void;
}

export function PartnerLoginView({
  apiHealth,
  isSubmitting,
  isWireframe,
  errorMessage,
  onSubmitLogin,
  onQuickDemoLogin,
  onRefreshHealth,
  onToggleWireframe,
}: PartnerLoginViewProps) {
  const [email, setEmail] = useState<string>('partner@fitgymq10.vn');
  const [password, setPassword] = useState<string>('FitGo@2026');

  const handleSubmit = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    if (isSubmitting) return;
    void onSubmitLogin(email, password);
  };

  return (
    <div className="min-h-screen bg-slateBg flex flex-col justify-center items-center px-4 py-10">
      <div className="w-full max-w-md mb-3 flex justify-end">
        <button
          type="button"
          aria-pressed={isWireframe}
          onClick={onToggleWireframe}
          className="btn-press h-9 inline-flex items-center gap-1.5 px-3 rounded-xl bg-navyFit hover:bg-slate-800 border border-slate-700 text-xs font-semibold text-white shadow-sm focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-orangeFit"
        >
          <Layers
            className={`w-3.5 h-3.5 shrink-0 ${
              isWireframe ? 'text-navyFit' : 'text-orangeFit'
            }`}
            aria-hidden="true"
          />
          <span>
            {isWireframe ? 'Chế độ: Low-Fi Wireframe' : 'Chế độ: High-Fi UI'}
          </span>
        </button>
      </div>
      <div className="w-full max-w-md bg-white rounded-3xl border border-slate-200 shadow-xl overflow-hidden">
        <div className="bg-navyFit text-white p-6 space-y-3">
          <div className="flex items-center justify-between gap-3">
            <div className="flex items-center gap-2.5 min-w-0">
              <FitGoBrandMark size="md" />
              <div className="min-w-0">
                <div className="flex items-center gap-1.5">
                  <span
                    translate="no"
                    className="font-heading font-extrabold text-lg leading-none tracking-tight text-white"
                  >
                    Fit<span className="text-emeraldFit">Go</span>
                  </span>
                  <span className="text-[10.5px] font-bold px-2 py-0.5 rounded-full bg-emeraldFit/18 text-emeraldFit border border-emeraldFit/35">
                    B2B Portal
                  </span>
                </div>
                <p className="text-[11px] text-slate-400 mt-0.5 truncate">
                  “Tập có kỷ luật – Nhận quà mỗi ngày”
                </p>
              </div>
            </div>
            <button
              type="button"
              onClick={onRefreshHealth}
              className="btn-press inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full bg-slate-800 border border-slate-700 text-[11px] font-semibold text-slate-200 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emeraldFit"
            >
              <span
                aria-hidden="true"
                className={`w-2 h-2 rounded-full ${
                  apiHealth.online ? 'bg-emeraldFit' : 'bg-orangeFit'
                }`}
              />
              <Activity className="w-3 h-3 text-emeraldFit" aria-hidden="true" />
              <span>
                {apiHealth.online ? 'API :4000 Sẵn sàng' : 'Backend Ngoại tuyến'}
              </span>
            </button>
          </div>

          <div>
            <div className="inline-flex items-center gap-1.5 text-emeraldFit text-xs font-bold">
              <Building2 className="w-4 h-4" aria-hidden="true" />
              <span>FitGo B2B Partner Portal</span>
            </div>
            <h1 className="font-heading font-extrabold text-xl mt-1 text-balance">
              Đăng nhập Quản trị Phòng Gym
            </h1>
            <p className="text-xs text-slate-300 mt-1">
              Cấp mã kích hoạt B2B2C cho hội viên, theo dõi KPI giữ chân và đối soát E-Voucher thời gian thực.
            </p>
          </div>
        </div>

        <div className="p-6 space-y-4">
          {!apiHealth.online && (
            <div
              role="status"
              className="p-3 rounded-2xl bg-orange-50 border border-orange-200 flex items-start gap-2.5 text-xs text-orange-900"
            >
              <AlertTriangle
                className="w-4 h-4 text-orangeFit shrink-0 mt-0.5"
                aria-hidden="true"
              />
              <div>
                <div className="font-bold">Backend Offline — Chưa kết nối :4000</div>
                <p className="text-[11px] text-orange-800 mt-0.5">
                  Hãy đảm bảo NestJS Backend đang chạy tại cổng 4000, sau đó bấm nút kiểm tra ở góc trên.
                </p>
              </div>
            </div>
          )}

          {errorMessage && (
            <div
              role="alert"
              aria-live="polite"
              className="p-3 rounded-2xl bg-red-50 border border-red-200 flex items-start gap-2.5 text-xs text-red-900"
            >
              <ShieldAlert
                className="w-4 h-4 text-red-600 shrink-0 mt-0.5"
                aria-hidden="true"
              />
              <div className="break-words">{errorMessage}</div>
            </div>
          )}

          <form onSubmit={handleSubmit} className="space-y-3.5">
            <div>
              <label
                htmlFor="partner-email"
                className="block text-xs font-semibold text-navyFit mb-1"
              >
                Email đối tác phòng gym
              </label>
              <div className="relative">
                <Mail
                  className="w-4 h-4 text-slate-400 absolute left-3.5 top-1/2 -translate-y-1/2 pointer-events-none"
                  aria-hidden="true"
                />
                <input
                  id="partner-email"
                  name="email"
                  type="email"
                  inputMode="email"
                  autoComplete="username"
                  spellCheck={false}
                  required
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  placeholder="partner@fitgymq10.vn…"
                  className="w-full pl-10 pr-3.5 py-2.5 rounded-xl border border-slate-300 text-xs text-navyFit placeholder:text-slate-400 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emeraldFit"
                />
              </div>
            </div>

            <div>
              <label
                htmlFor="partner-password"
                className="block text-xs font-semibold text-navyFit mb-1"
              >
                Mật khẩu
              </label>
              <div className="relative">
                <Lock
                  className="w-4 h-4 text-slate-400 absolute left-3.5 top-1/2 -translate-y-1/2 pointer-events-none"
                  aria-hidden="true"
                />
                <input
                  id="partner-password"
                  name="password"
                  type="password"
                  autoComplete="current-password"
                  required
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder="Nhập mật khẩu…"
                  className="w-full pl-10 pr-3.5 py-2.5 rounded-xl border border-slate-300 text-xs text-navyFit placeholder:text-slate-400 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emeraldFit"
                />
              </div>
            </div>

            <button
              type="submit"
              disabled={isSubmitting}
              className="btn-press w-full py-3 px-4 rounded-xl bg-navyFit hover:bg-slate-800 disabled:opacity-60 disabled:cursor-not-allowed text-white font-heading font-bold text-xs shadow-sm inline-flex items-center justify-center gap-2 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emeraldFit"
            >
              <KeyRound className="w-4 h-4" aria-hidden="true" />
              <span>{isSubmitting ? 'Đang đăng nhập…' : 'Đăng nhập Partner Portal'}</span>
            </button>
          </form>

          <div className="pt-3 border-t border-slate-100 space-y-2">
            <button
              type="button"
              disabled={isSubmitting}
              onClick={() => void onQuickDemoLogin()}
              className="btn-press w-full py-2.5 px-4 rounded-xl bg-emeraldFit hover:bg-emerald-600 disabled:opacity-60 disabled:cursor-not-allowed text-white font-heading font-bold text-xs shadow-sm inline-flex items-center justify-center gap-2 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-navyFit"
            >
              <Sparkles className="w-4 h-4" aria-hidden="true" />
              <span>
                {isSubmitting
                  ? 'Đang kết nối…'
                  : 'Đăng nhập nhanh FitGym Q.10 (Demo)'}
              </span>
            </button>
            <p className="text-[11px] text-slate-500 text-center">
              Chỉ tài khoản vai trò <code translate="no">GYM_PARTNER</code> hoặc{' '}
              <code translate="no">ADMIN</code> mới được phép truy cập.
            </p>
          </div>
        </div>
      </div>
    </div>
  );
}
