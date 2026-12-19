'use client';

import { useCallback, useEffect, useState } from 'react';
import { AlertTriangle, Building2, RefreshCw, ShieldCheck } from 'lucide-react';
import { B2bCodePanel } from '@/components/B2bCodePanel';
import { FitGoBrandMark } from '@/components/FitGoBrandMark';
import { KpiGrid } from '@/components/KpiGrid';
import { PartnerLoginView } from '@/components/PartnerLoginView';
import { PortalHeader } from '@/components/PortalHeader';
import { ToastContainer } from '@/components/ToastContainer';
import { VoucherReconciliationTable } from '@/components/VoucherReconciliationTable';
import {
  checkApiHealth,
  createPortalCode,
  fetchPortalCodes,
  fetchPortalDashboard,
  fetchPortalRedemptions,
  loginPartner,
  markPortalRedemptionUsed,
  MOBILE_DEMO_URL,
  PortalApiError,
  resetDemoDatabase,
} from '@/lib/api';
import {
  ApiHealthState,
  B2bMembershipCode,
  PortalDashboardData,
  PortalSession,
  ToastItem,
  VoucherRedemptionRecord,
} from '@/types/portal';

const SESSION_STORAGE_KEY = 'fitgo_partner_session_v1';

const EMPTY_DASHBOARD: PortalDashboardData = {
  gymPartner: {
    id: 'seed-gym-fitgym-q10',
    name: 'FitGym Q.10',
    district: 'Quận 10',
    address: '268 Lý Thường Kiệt, P.14, Quận 10, TP.HCM',
    partnerTier: 'PILOT',
    memberQuota: 500,
  },
  kpis: {
    activatedMembersCount: 0,
    gymMembersCount: 0,
    totalQuota: 500,
    totalCodesCount: 0,
    availableCodesCount: 0,
    activationRate: 0,
    retentionRate: 0,
    voucherRedemptionsCount: 0,
    totalFitPointsRedeemed: 0,
    estimatedCommissionVnd: 0,
  },
};

function formatTimeNow(): string {
  return new Intl.DateTimeFormat('vi-VN', {
    hour: '2-digit',
    minute: '2-digit',
    second: '2-digit',
  }).format(new Date());
}

export default function PartnerPortalPage() {
  const [session, setSession] = useState<PortalSession | null>(null);
  const [authError, setAuthError] = useState<string | null>(null);
  const [isLoggingIn, setIsLoggingIn] = useState<boolean>(false);

  const [dashboard, setDashboard] =
    useState<PortalDashboardData>(EMPTY_DASHBOARD);
  const [codes, setCodes] = useState<B2bMembershipCode[]>([]);
  const [lastCreatedCode, setLastCreatedCode] =
    useState<B2bMembershipCode | null>(null);
  const [redemptions, setRedemptions] = useState<VoucherRedemptionRecord[]>([]);

  const [isRefreshing, setIsRefreshing] = useState<boolean>(false);
  const [isCreatingCode, setIsCreatingCode] = useState<boolean>(false);
  const [confirmingRedemptionCode, setConfirmingRedemptionCode] = useState<
    string | null
  >(null);
  const [isResetting, setIsResetting] = useState<boolean>(false);
  const [autoRefresh, setAutoRefresh] = useState<boolean>(true);
  const [isWireframe, setIsWireframe] = useState<boolean>(false);
  const [lastSyncedAt, setLastSyncedAt] = useState<string>('');
  const [toasts, setToasts] = useState<ToastItem[]>([]);

  const [apiHealth, setApiHealth] = useState<ApiHealthState>({
    online: false,
    dbStatus: 'đang kiểm tra…',
    redisStatus: 'đang kiểm tra…',
    checkedAt: '',
  });

  const pushToast = useCallback(
    (title: string, message: string, tone: ToastItem['tone'] = 'success') => {
      const id = `${Date.now()}-${Math.random().toString(36).slice(2, 7)}`;
      setToasts((prev) => [...prev, { id, title, message, tone }]);
      setTimeout(() => {
        setToasts((prev) => prev.filter((item) => item.id !== id));
      }, 3600);
    },
    [],
  );

  const dismissToast = useCallback((id: string) => {
    setToasts((prev) => prev.filter((item) => item.id !== id));
  }, []);

  const probeHealth = useCallback(async () => {
    try {
      const health = await checkApiHealth();
      setApiHealth({
        online: health.online,
        dbStatus: health.dbStatus,
        redisStatus: health.redisStatus,
        checkedAt: formatTimeNow(),
      });
      return true;
    } catch {
      setApiHealth({
        online: false,
        dbStatus: 'offline',
        redisStatus: 'fallback_mode',
        checkedAt: formatTimeNow(),
      });
      return false;
    }
  }, []);

  const syncPortalData = useCallback(
    async (activeSession: PortalSession, silent = false) => {
      if (!silent) {
        setIsRefreshing(true);
      }
      try {
        const [healthOk, dashData, codeList, redemptionList] =
          await Promise.all([
            probeHealth(),
            fetchPortalDashboard(activeSession.accessToken),
            fetchPortalCodes(activeSession.accessToken),
            fetchPortalRedemptions(activeSession.accessToken),
          ]);

        if (healthOk) {
          setDashboard(dashData);
          setCodes(codeList);
          setRedemptions(redemptionList);
          setLastSyncedAt(formatTimeNow());
        }
      } catch (err) {
        if (err instanceof PortalApiError) {
          if (err.statusCode === 401 || err.statusCode === 403) {
            setSession(null);
            if (typeof window !== 'undefined') {
              window.sessionStorage.removeItem(SESSION_STORAGE_KEY);
            }
            setAuthError(err.message);
            return;
          }
          if (err.statusCode === 0) {
            setApiHealth((prev) => ({
              ...prev,
              online: false,
              dbStatus: 'offline',
            }));
          }
          if (!silent) {
            pushToast('Không thể đồng bộ dữ liệu', err.message, 'warning');
          }
        }
      } finally {
        if (!silent) {
          setIsRefreshing(false);
        }
      }
    },
    [probeHealth, pushToast],
  );

  // Sync ?mode=lowfi query parameter on mount
  useEffect(() => {
    if (typeof window === 'undefined') return;
    const params = new URLSearchParams(window.location.search);
    if (params.get('mode') === 'lowfi') {
      setIsWireframe(true);
    }
  }, []);

  // Apply wireframe-mode class onto document body & html
  useEffect(() => {
    if (typeof document === 'undefined') return;
    document.documentElement.classList.toggle('wireframe-mode', isWireframe);
    document.body.classList.toggle('wireframe-mode', isWireframe);
    return () => {
      document.documentElement.classList.remove('wireframe-mode');
      document.body.classList.remove('wireframe-mode');
    };
  }, [isWireframe]);

  // Restore stored session & probe backend on initial mount
  useEffect(() => {
    void probeHealth();
    if (typeof window === 'undefined') return;
    const raw = window.sessionStorage.getItem(SESSION_STORAGE_KEY);
    if (!raw) return;
    try {
      const saved = JSON.parse(raw) as PortalSession;
      if (saved?.accessToken && saved?.user?.role) {
        setSession(saved);
        void syncPortalData(saved);
      }
    } catch {
      window.sessionStorage.removeItem(SESSION_STORAGE_KEY);
    }
  }, [probeHealth, syncPortalData]);

  // Auto-refresh every 5s and on window focus when logged in
  useEffect(() => {
    if (!session) return;

    const handleFocus = () => {
      void syncPortalData(session, true);
    };
    window.addEventListener('focus', handleFocus);

    let timer: ReturnType<typeof setInterval> | null = null;
    if (autoRefresh) {
      timer = setInterval(() => {
        void syncPortalData(session, true);
      }, 5000);
    }

    return () => {
      window.removeEventListener('focus', handleFocus);
      if (timer) clearInterval(timer);
    };
  }, [session, autoRefresh, syncPortalData]);

  const handleLogin = async (email: string, password: string) => {
    setIsLoggingIn(true);
    setAuthError(null);
    try {
      const nextSession = await loginPartner(email, password);
      setSession(nextSession);
      if (typeof window !== 'undefined') {
        window.sessionStorage.setItem(
          SESSION_STORAGE_KEY,
          JSON.stringify(nextSession),
        );
      }
      await syncPortalData(nextSession);
      pushToast(
        'Đăng nhập thành công',
        `Chào mừng ${nextSession.user.fullName} quay lại FitGo Partner Portal.`,
        'success',
      );
    } catch (err) {
      const msg =
        err instanceof Error
          ? err.message
          : 'Không thể đăng nhập. Vui lòng thử lại.';
      setAuthError(msg);
    } finally {
      setIsLoggingIn(false);
    }
  };

  const handleQuickDemoLogin = async () => {
    await handleLogin('partner@fitgymq10.vn', 'FitGo@2026');
  };

  const handleLogout = () => {
    setSession(null);
    setLastCreatedCode(null);
    if (typeof window !== 'undefined') {
      window.sessionStorage.removeItem(SESSION_STORAGE_KEY);
    }
  };

  const handleGenerateCode = async (
    planName: string,
    durationDays: number,
    memberNote: string,
  ) => {
    if (!session) return;
    setIsCreatingCode(true);
    try {
      const created = await createPortalCode(session.accessToken, {
        durationDays,
        planName,
        note: memberNote,
      });
      setLastCreatedCode(created);
      await syncPortalData(session, true);
      pushToast(
        `Đã cấp mã ${created.code}`,
        'Trạng thái: Sẵn sàng (Chưa dùng). Bấm Sao chép để gửi cho hội viên.',
        'success',
      );
    } catch (err) {
      const msg =
        err instanceof Error ? err.message : 'Không thể tạo mã B2B2C.';
      pushToast('Cấp mã thất bại', msg, 'warning');
    } finally {
      setIsCreatingCode(false);
    }
  };

  const handleCopyCode = (code: string) => {
    if (typeof navigator !== 'undefined' && navigator.clipboard) {
      void navigator.clipboard.writeText(code).catch(() => undefined);
    }
    pushToast(
      'Đã sao chép mã B2B2C',
      `Mã ${code} đã được lưu vào bộ nhớ tạm.`,
      'info',
    );
  };

  const handleResetDemo = async () => {
    if (!session || isResetting) return;
    setIsResetting(true);
    try {
      await resetDemoDatabase();
      setLastCreatedCode(null);
      await syncPortalData(session);
      pushToast(
        'Đã đặt lại dữ liệu Demo',
        'Khôi phục toàn bộ CSDL PostgreSQL về trạng thái seed chuẩn (FITGOGYM26 sẵn sàng).',
        'info',
      );
    } catch (err) {
      const msg =
        err instanceof Error
          ? err.message
          : 'Không thể khôi phục dữ liệu mẫu.';
      pushToast('Reset Demo thất bại', msg, 'warning');
    } finally {
      setIsResetting(false);
    }
  };

  const handleMarkRedemptionUsed = async (redemptionCode: string) => {
    if (!session || confirmingRedemptionCode) return;
    setConfirmingRedemptionCode(redemptionCode);
    try {
      const updated = await markPortalRedemptionUsed(
        session.accessToken,
        redemptionCode,
      );
      setRedemptions((prev) =>
        prev.map((item) =>
          item.redemptionCode === updated.redemptionCode ? updated : item,
        ),
      );
      pushToast(
        `Đã đối soát ${updated.redemptionCode}`,
        `E-Voucher của ${updated.user.fullName} đã chuyển sang trạng thái Đã sử dụng (USED).`,
        'success',
      );
    } catch (err) {
      const msg =
        err instanceof Error
          ? err.message
          : 'Không thể xác nhận sử dụng E-Voucher.';
      pushToast('Đối soát thất bại', msg, 'warning');
    } finally {
      setConfirmingRedemptionCode(null);
    }
  };

  const handleToggleWireframe = () => {
    const next = !isWireframe;
    setIsWireframe(next);
    pushToast(
      next ? 'Đã bật Low-Fi Wireframe' : 'Đã bật High-Fi UI',
      next
        ? 'Đã bật Low-Fi Wireframe — Hiển thị khung xương bố cục phục vụ đối chiếu thiết kế.'
        : 'Đã bật High-Fi UI — Hiển thị đầy đủ màu sắc Design System & nhận diện FitGo.',
      next ? 'info' : 'success',
    );
  };

  const effectiveMobileUrl = isWireframe
    ? `${MOBILE_DEMO_URL}${MOBILE_DEMO_URL.includes('?') ? '&' : '?'}mode=lowfi`
    : MOBILE_DEMO_URL;

  if (!session) {
    return (
      <>
        <PartnerLoginView
          apiHealth={apiHealth}
          isSubmitting={isLoggingIn}
          isWireframe={isWireframe}
          errorMessage={authError}
          onSubmitLogin={handleLogin}
          onQuickDemoLogin={handleQuickDemoLogin}
          onRefreshHealth={() => void probeHealth()}
          onToggleWireframe={handleToggleWireframe}
        />
        <ToastContainer toasts={toasts} onDismiss={dismissToast} />
      </>
    );
  }

  return (
    <div className="min-h-screen flex flex-col">
      <PortalHeader
        gymName={dashboard.gymPartner.name}
        user={session.user}
        apiHealth={apiHealth}
        isRefreshing={isRefreshing}
        isResetting={isResetting}
        autoRefresh={autoRefresh}
        isWireframe={isWireframe}
        lastSyncedAt={lastSyncedAt}
        onToggleAutoRefresh={() => setAutoRefresh((prev) => !prev)}
        onToggleWireframe={handleToggleWireframe}
        onRefreshNow={() => void syncPortalData(session)}
        onResetDemo={() => void handleResetDemo()}
        onLogout={handleLogout}
        mobileDemoUrl={effectiveMobileUrl}
      />

      <main
        id="main-content"
        className="flex-1 max-w-7xl mx-auto w-full px-4 sm:px-6 py-6 space-y-6"
      >
        {!apiHealth.online && (
          <div
            role="status"
            aria-live="polite"
            className="p-4 rounded-2xl bg-orange-50 border border-orange-200 flex flex-wrap items-center justify-between gap-3"
          >
            <div className="flex items-center gap-2.5 text-xs text-orange-900">
              <AlertTriangle
                className="w-4 h-4 text-orangeFit shrink-0"
                aria-hidden="true"
              />
              <span>
                <strong>Backend Offline — Chế độ Dự phòng:</strong> Đang hiển thị dữ liệu đồng bộ gần nhất.
              </span>
            </div>
            <button
              type="button"
              onClick={() => void syncPortalData(session)}
              className="btn-press inline-flex items-center gap-1.5 px-3 py-1.5 rounded-xl bg-orangeFit text-white text-xs font-bold focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-navyFit"
            >
              <RefreshCw className="w-3.5 h-3.5" aria-hidden="true" />
              <span>Thử kết nối lại</span>
            </button>
          </div>
        )}

        {/* Hero Banner */}
        <section className="bg-navyFit text-white rounded-3xl p-6 flex flex-col md:flex-row md:items-center justify-between gap-4 shadow-lg">
          <div>
            <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-emeraldFit/20 text-emeraldFit text-xs font-bold mb-2">
              <Building2 className="w-4 h-4" aria-hidden="true" />
              <span>FitGo Partner Portal • Mô hình B2B2C &amp; B2B Reward Hub</span>
            </div>
            <h1 className="font-heading font-extrabold text-xl sm:text-2xl text-balance">
              Quản trị Đối tác Phòng Gym &amp; Đối soát E-Voucher
            </h1>
            <p className="text-sm text-slate-300 mt-1 max-w-2xl">
              Cấp mã quyền lợi FitGo Premium cho hội viên tại quầy, theo dõi tỷ lệ duy trì (Retention Rate) và đối soát e-voucher từ 3 nhóm đối tác.
            </p>
          </div>

          <div className="flex items-center gap-3 bg-slate-800/90 p-3.5 rounded-2xl border border-slate-700 shrink-0">
            <FitGoBrandMark size="md" />
            <div>
              <div className="text-xs text-slate-400">
                {dashboard.gymPartner.district} • Hạng {dashboard.gymPartner.partnerTier}
              </div>
              <div className="font-bold text-sm text-white">
                {dashboard.gymPartner.name}
              </div>
              <div className="text-[11px] text-emeraldFit mt-0.5 inline-flex items-center gap-1">
                <ShieldCheck className="w-3.5 h-3.5" aria-hidden="true" />
                <span>
                  DB: {apiHealth.dbStatus} | Redis: {apiHealth.redisStatus}
                </span>
              </div>
            </div>
          </div>
        </section>

        {/* 4 KPI Cards */}
        <KpiGrid kpis={dashboard.kpis} />

        {/* Two-column Workspace */}
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">
          <B2bCodePanel
            codes={codes}
            lastCreatedCode={lastCreatedCode}
            isCreating={isCreatingCode}
            onGenerateCode={handleGenerateCode}
            onCopyCode={handleCopyCode}
          />
          <VoucherReconciliationTable
            redemptions={redemptions}
            confirmingCode={confirmingRedemptionCode}
            onMarkUsed={(code) => void handleMarkRedemptionUsed(code)}
          />
        </div>
      </main>

      <ToastContainer toasts={toasts} onDismiss={dismissToast} />
    </div>
  );
}
