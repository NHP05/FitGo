'use client';

import {
  Activity,
  ExternalLink,
  Layers,
  LogOut,
  RefreshCw,
  RotateCcw,
  Smartphone,
} from 'lucide-react';
import { FitGoBrandMark } from '@/components/FitGoBrandMark';
import { ApiHealthState, PortalUser } from '@/types/portal';

interface PortalHeaderProps {
  gymName: string;
  user: PortalUser;
  apiHealth: ApiHealthState;
  isRefreshing: boolean;
  isResetting: boolean;
  autoRefresh: boolean;
  isWireframe: boolean;
  lastSyncedAt: string;
  onToggleAutoRefresh: () => void;
  onToggleWireframe: () => void;
  onRefreshNow: () => void;
  onResetDemo: () => void;
  onLogout: () => void;
  mobileDemoUrl: string;
}

export function PortalHeader({
  gymName,
  user,
  apiHealth,
  isRefreshing,
  isResetting,
  autoRefresh,
  isWireframe,
  lastSyncedAt,
  onToggleAutoRefresh,
  onToggleWireframe,
  onRefreshNow,
  onResetDemo,
  onLogout,
  mobileDemoUrl,
}: PortalHeaderProps) {
  return (
    <header className="sticky top-0 z-40 bg-navyFit text-white border-b border-slate-800 shadow-lg">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 py-2.5 flex flex-wrap xl:flex-nowrap items-center justify-between gap-2.5">
        {/* Left: Emblem + FitGo Wordmark + Pill */}
        <div className="flex items-center gap-2.5 min-w-0">
          <FitGoBrandMark size="md" />
          <div className="min-w-0">
            <div className="flex items-center gap-2 flex-wrap">
              <span
                translate="no"
                className="font-heading font-extrabold text-lg leading-none tracking-tight text-white"
              >
                Fit<span className="text-emeraldFit">Go</span>
              </span>
              <span className="text-[10.5px] font-bold px-2 py-0.5 rounded-full bg-emeraldFit/18 text-emeraldFit border border-emeraldFit/35 whitespace-nowrap">
                B2B Portal · {gymName}
              </span>
            </div>
            <p className="text-[11px] text-slate-400 truncate max-w-[240px] xl:max-w-[280px] mt-0.5">
              {user.fullName} ({user.email})
              {lastSyncedAt ? ` • Đồng bộ ${lastSyncedAt}` : ''}
            </p>
          </div>
        </div>

        {/* Right: Uniform height (36px) rounded-xl actions */}
        <div className="flex flex-wrap xl:flex-nowrap items-center gap-1.5 shrink-0">
          <button
            type="button"
            aria-pressed={isWireframe}
            onClick={onToggleWireframe}
            className="btn-press h-9 inline-flex items-center gap-1.5 px-2.5 rounded-xl bg-slate-800 hover:bg-slate-700 border border-slate-600 text-[11.5px] font-semibold text-slate-100 whitespace-nowrap focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-orangeFit"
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

          <button
            type="button"
            disabled={isRefreshing}
            onClick={onRefreshNow}
            aria-label="Làm mới dữ liệu và kiểm tra kết nối API"
            className="btn-press h-9 inline-flex items-center gap-1.5 px-2.5 rounded-xl bg-slate-800 hover:bg-slate-700 disabled:opacity-60 border border-slate-700 text-[11.5px] font-semibold text-slate-100 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emeraldFit"
            title={`DB: ${apiHealth.dbStatus} | Redis: ${apiHealth.redisStatus}`}
          >
            <span
              aria-hidden="true"
              className={`w-2 h-2 rounded-full shrink-0 ${
                apiHealth.online ? 'bg-emeraldFit' : 'bg-orangeFit'
              }`}
            />
            <Activity className="w-3.5 h-3.5 text-emeraldFit shrink-0" aria-hidden="true" />
            <span className="whitespace-nowrap">
              {apiHealth.online ? 'API :4000 Kết nối' : 'Backend Offline'}
            </span>
            <RefreshCw
              className={`w-3.5 h-3.5 text-slate-400 shrink-0 ${
                isRefreshing ? 'animate-spin' : ''
              }`}
              aria-hidden="true"
            />
          </button>

          <button
            type="button"
            role="switch"
            aria-checked={autoRefresh}
            onClick={onToggleAutoRefresh}
            className={`btn-press h-9 inline-flex items-center gap-1.5 px-2.5 rounded-xl border text-[11.5px] font-semibold whitespace-nowrap focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emeraldFit ${
              autoRefresh
                ? 'bg-emerald-950/60 border-emeraldFit/50 text-emerald-300'
                : 'bg-slate-800 border-slate-700 text-slate-300'
            }`}
          >
            <span
              aria-hidden="true"
              className={`w-2 h-2 rounded-full ${
                autoRefresh ? 'bg-emeraldFit' : 'bg-slate-500'
              }`}
            />
            <span>Auto 5s</span>
          </button>

          <a
            href={mobileDemoUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="btn-press h-9 inline-flex items-center gap-1.5 px-2.5 rounded-xl bg-emeraldFit hover:bg-emerald-600 text-white text-[11.5px] font-semibold shadow-sm whitespace-nowrap focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white"
          >
            <Smartphone className="w-3.5 h-3.5 shrink-0" aria-hidden="true" />
            <span>Mở Mobile App</span>
            <ExternalLink className="w-3 h-3 shrink-0" aria-hidden="true" />
          </a>

          <button
            type="button"
            disabled={isResetting}
            onClick={onResetDemo}
            className="btn-press h-9 inline-flex items-center gap-1.5 px-2.5 rounded-xl bg-slate-800 hover:bg-slate-700 disabled:opacity-60 border border-slate-600 text-[11.5px] font-semibold text-slate-100 whitespace-nowrap focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-orangeFit"
          >
            <RotateCcw
              className={`w-3.5 h-3.5 text-orangeFit shrink-0 ${
                isResetting ? 'animate-spin' : ''
              }`}
              aria-hidden="true"
            />
            <span>{isResetting ? 'Đang đặt lại…' : 'Reset Demo'}</span>
          </button>

          <button
            type="button"
            onClick={onLogout}
            aria-label="Đăng xuất khỏi Partner Portal"
            className="btn-press h-9 inline-flex items-center gap-1.5 px-2.5 rounded-xl bg-slate-800 hover:bg-slate-700 border border-slate-700 text-[11.5px] font-semibold text-slate-200 whitespace-nowrap focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-orangeFit"
          >
            <LogOut className="w-3.5 h-3.5 text-slate-300 shrink-0" aria-hidden="true" />
            <span className="hidden sm:inline">Đăng xuất</span>
          </button>
        </div>
      </div>
    </header>
  );
}
