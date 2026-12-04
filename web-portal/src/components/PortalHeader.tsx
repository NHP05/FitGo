'use client';

import {
  Activity,
  ExternalLink,
  LogOut,
  RefreshCw,
  RotateCcw,
  Smartphone,
} from 'lucide-react';
import { ApiHealthState, PortalUser } from '@/types/portal';

interface PortalHeaderProps {
  gymName: string;
  user: PortalUser;
  apiHealth: ApiHealthState;
  isRefreshing: boolean;
  isResetting: boolean;
  autoRefresh: boolean;
  lastSyncedAt: string;
  onToggleAutoRefresh: () => void;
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
  lastSyncedAt,
  onToggleAutoRefresh,
  onRefreshNow,
  onResetDemo,
  onLogout,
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
                {gymName}
              </span>
            </div>
            <p className="text-xs text-slate-300 truncate">
              {user.fullName} ({user.email})
              {lastSyncedAt ? ` • Đồng bộ lúc ${lastSyncedAt}` : ''}
            </p>
          </div>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          {/* API Health + Manual Sync */}
          <button
            type="button"
            disabled={isRefreshing}
            onClick={onRefreshNow}
            aria-label="Làm mới dữ liệu và kiểm tra sức khỏe NestJS API"
            className="btn-press inline-flex items-center gap-2 px-3 py-2 rounded-xl bg-slate-800 hover:bg-slate-700 disabled:opacity-60 border border-slate-700 text-xs font-medium text-slate-100 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emeraldFit"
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
                : 'Backend Offline — Chế độ Dự phòng'}
            </span>
            <RefreshCw
              className={`w-3.5 h-3.5 text-slate-400 ${
                isRefreshing ? 'animate-spin' : ''
              }`}
              aria-hidden="true"
            />
          </button>

          {/* Auto Refresh 5s Toggle */}
          <button
            type="button"
            role="switch"
            aria-checked={autoRefresh}
            onClick={onToggleAutoRefresh}
            className={`btn-press inline-flex items-center gap-1.5 px-2.5 py-2 rounded-xl border text-xs font-semibold focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emeraldFit ${
              autoRefresh
                ? 'bg-emerald-950/60 border-emeraldFit/60 text-emerald-300'
                : 'bg-slate-800 border-slate-700 text-slate-300'
            }`}
          >
            <span
              aria-hidden="true"
              className={`w-2 h-2 rounded-full ${
                autoRefresh ? 'bg-emeraldFit' : 'bg-slate-500'
              }`}
            />
            <span>Tự động 5s</span>
          </button>

          {/* Link to Mobile App Demo */}
          <a
            href={mobileDemoUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="btn-press inline-flex items-center gap-1.5 px-3 py-2 rounded-xl bg-emeraldFit hover:bg-emerald-600 text-white text-xs font-semibold shadow-sm focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white"
          >
            <Smartphone className="w-3.5 h-3.5" aria-hidden="true" />
            <span>Mở Mobile App</span>
            <ExternalLink className="w-3 h-3" aria-hidden="true" />
          </a>

          {/* Reset Demo Data */}
          <button
            type="button"
            disabled={isResetting}
            onClick={onResetDemo}
            className="btn-press inline-flex items-center gap-1.5 px-3 py-2 rounded-xl bg-slate-800 hover:bg-slate-700 disabled:opacity-60 border border-slate-600 text-xs font-semibold text-slate-100 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-orangeFit"
          >
            <RotateCcw
              className={`w-3.5 h-3.5 text-orangeFit ${
                isResetting ? 'animate-spin' : ''
              }`}
              aria-hidden="true"
            />
            <span>{isResetting ? 'Đang đặt lại…' : 'Reset Demo'}</span>
          </button>

          {/* Logout */}
          <button
            type="button"
            onClick={onLogout}
            aria-label="Đăng xuất khỏi Partner Portal"
            className="btn-press inline-flex items-center gap-1.5 px-2.5 py-2 rounded-xl bg-slate-800 hover:bg-slate-700 border border-slate-700 text-xs font-semibold text-slate-200 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-orangeFit"
          >
            <LogOut className="w-3.5 h-3.5 text-slate-300" aria-hidden="true" />
            <span className="hidden sm:inline">Đăng xuất</span>
          </button>
        </div>
      </div>
    </header>
  );
}
