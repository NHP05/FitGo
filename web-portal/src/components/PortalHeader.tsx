'use client';

import {
  Activity,
  ExternalLink,
  RefreshCw,
  RotateCcw,
  Smartphone,
} from 'lucide-react';
import { ApiHealthState } from '@/types/portal';

interface PortalHeaderProps {
  apiHealth: ApiHealthState;
  isCheckingHealth: boolean;
  onRefreshHealth: () => void;
  onResetDemo: () => void;
  mobileDemoUrl: string;
}

export function PortalHeader({
  apiHealth,
  isCheckingHealth,
  onRefreshHealth,
  onResetDemo,
  mobileDemoUrl,
}: PortalHeaderProps) {
  return (
    <header className="sticky top-0 z-40 bg-navyFit text-white border-b border-slate-800 shadow-md">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 py-3 flex flex-wrap items-center justify-between gap-3">
        <div className="flex items-center gap-3 min-w-0">
          <div className="bg-white rounded-xl px-2.5 py-1.5 flex items-center shrink-0">
            <img
              src="/assets/fitgo-logo.svg"
              alt="Logo FitGo"
              width={118}
              height={36}
              className="h-7 w-auto"
            />
          </div>
          <div className="min-w-0">
            <div className="flex items-center gap-2 flex-wrap">
              <span
                translate="no"
                className="font-heading font-extrabold text-sm sm:text-base tracking-tight text-white"
              >
                B2B Partner Portal
              </span>
              <span className="text-[11px] font-semibold px-2 py-0.5 rounded-full bg-emeraldFit/20 text-emeraldFit border border-emeraldFit/30">
                CV08 Production Frame
              </span>
            </div>
            <p className="text-xs text-slate-300 truncate">
              “Tập có kỷ luật – Nhận quà mỗi ngày” • FitGym Q.10 (Thí điểm #01)
            </p>
          </div>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          {/* API Health Badge */}
          <button
            type="button"
            onClick={onRefreshHealth}
            aria-label="Kiểm tra lại kết nối NestJS API"
            className="btn-press inline-flex items-center gap-2 px-3 py-2 rounded-xl bg-slate-800 hover:bg-slate-700 border border-slate-700 text-xs font-medium text-slate-100 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emeraldFit"
            title={`DB: ${apiHealth.dbStatus} | Redis: ${apiHealth.redisStatus}`}
          >
            <span
              aria-hidden="true"
              className={`w-2 h-2 rounded-full ${
                apiHealth.online ? 'bg-emeraldFit' : 'bg-orangeFit'
              }`}
            />
            <Activity className="w-3.5 h-3.5 text-emeraldFit" aria-hidden="true" />
            <span>
              {apiHealth.online
                ? 'NestJS API: Kết nối'
                : 'NestJS API: Ngoại tuyến (Demo)'}
            </span>
            <RefreshCw
              className={`w-3.5 h-3.5 text-slate-400 ${
                isCheckingHealth ? 'animate-spin' : ''
              }`}
              aria-hidden="true"
            />
          </button>

          {/* Link to Mobile App Demo */}
          <a
            href={mobileDemoUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="btn-press inline-flex items-center gap-1.5 px-3 py-2 rounded-xl bg-emeraldFit hover:bg-emerald-600 text-white text-xs font-semibold shadow-sm focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white"
          >
            <Smartphone className="w-3.5 h-3.5" aria-hidden="true" />
            <span>Mở Mobile App Demo</span>
            <ExternalLink className="w-3 h-3" aria-hidden="true" />
          </a>

          {/* Reset Demo Data */}
          <button
            type="button"
            onClick={onResetDemo}
            className="btn-press inline-flex items-center gap-1.5 px-3 py-2 rounded-xl bg-slate-800 hover:bg-slate-700 border border-slate-600 text-xs font-semibold text-slate-100 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-orangeFit"
          >
            <RotateCcw className="w-3.5 h-3.5 text-orangeFit" aria-hidden="true" />
            <span>Reset Demo</span>
          </button>
        </div>
      </div>
    </header>
  );
}
