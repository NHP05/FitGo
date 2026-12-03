'use client';

import { useCallback, useEffect, useState } from 'react';
import { Building2, ShieldCheck } from 'lucide-react';
import { B2bCodePanel } from '@/components/B2bCodePanel';
import { KpiGrid } from '@/components/KpiGrid';
import { PortalHeader } from '@/components/PortalHeader';
import { ToastContainer } from '@/components/ToastContainer';
import { VoucherReconciliationTable } from '@/components/VoucherReconciliationTable';
import { INITIAL_CODES, INITIAL_REDEMPTIONS } from '@/data/seed';
import {
  ApiHealthState,
  B2bMembershipCode,
  ToastItem,
  VoucherRedemptionRecord,
} from '@/types/portal';

const API_BASE_URL =
  process.env.NEXT_PUBLIC_API_URL ?? 'http://localhost:4000/api/v1';
const MOBILE_DEMO_URL =
  process.env.NEXT_PUBLIC_MOBILE_DEMO_URL ?? 'http://localhost:3001';

export default function PartnerPortalPage() {
  const [codes, setCodes] = useState<B2bMembershipCode[]>([...INITIAL_CODES]);
  const [lastCreatedCode, setLastCreatedCode] = useState<B2bMembershipCode | null>(null);
  const [redemptions, setRedemptions] = useState<VoucherRedemptionRecord[]>([
    ...INITIAL_REDEMPTIONS,
  ]);
  const [activatedMembers, setActivatedMembers] = useState<number>(428);
  const [voucherRedeemCount, setVoucherRedeemCount] = useState<number>(1142);
  const [toasts, setToasts] = useState<ToastItem[]>([]);
  const [isCheckingHealth, setIsCheckingHealth] = useState<boolean>(false);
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
      }, 3400);
    },
    [],
  );

  const dismissToast = useCallback((id: string) => {
    setToasts((prev) => prev.filter((item) => item.id !== id));
  }, []);

  const checkApiHealth = useCallback(async () => {
    setIsCheckingHealth(true);
    try {
      const controller = new AbortController();
      const timer = setTimeout(() => controller.abort(), 1800);
      const res = await fetch(`${API_BASE_URL}/health`, {
        signal: controller.signal,
        cache: 'no-store',
      });
      clearTimeout(timer);
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      const data = (await res.json()) as {
        status?: string;
        dbStatus?: string;
        redisStatus?: string;
      };
      setApiHealth({
        online: data.status === 'ok',
        dbStatus: data.dbStatus ?? 'unknown',
        redisStatus: data.redisStatus ?? 'unknown',
        checkedAt: new Intl.DateTimeFormat('vi-VN', {
          hour: '2-digit',
          minute: '2-digit',
          second: '2-digit',
        }).format(new Date()),
      });
    } catch {
      setApiHealth({
        online: false,
        dbStatus: 'offline (demo-fallback)',
        redisStatus: 'offline (demo-fallback)',
        checkedAt: '',
      });
    } finally {
      setIsCheckingHealth(false);
    }
  }, []);

  useEffect(() => {
    void checkApiHealth();
  }, [checkApiHealth]);

  const handleGenerateCode = (planName: string, memberNote: string) => {
    const suffix = Math.floor(1000 + Math.random() * 9000);
    const codeText = `FG-GYM-${suffix}`;
    const nowFormatted = new Intl.DateTimeFormat('vi-VN', {
      day: '2-digit',
      month: '2-digit',
      year: 'numeric',
      hour: '2-digit',
      minute: '2-digit',
    }).format(new Date());

    const created: B2bMembershipCode = {
      id: `code-${Date.now()}`,
      code: codeText,
      planName,
      memberNote: memberNote.trim() || 'Khách mới tại quầy lễ tân',
      status: 'ready',
      createdAt: nowFormatted,
    };

    setCodes((prev) => [created, ...prev]);
    setLastCreatedCode(created);
    pushToast(
      `Đã cấp mã ${codeText}`,
      'Trạng thái: Sẵn sàng (Chưa dùng). Bấm Sao chép để gửi cho hội viên.',
      'success',
    );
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

  const handleSimulateActivate = (id: string) => {
    let activatedCode = '';
    setCodes((prev) =>
      prev.map((item) => {
        if (item.id !== id) return item;
        activatedCode = item.code;
        return {
          ...item,
          status: 'activated',
          activatedBy: item.memberNote,
        };
      }),
    );
    setActivatedMembers((prev) => prev + 1);
    pushToast(
      'Đồng bộ kích hoạt thành công',
      `Mã ${activatedCode} đã chuyển sang trạng thái Đã kích hoạt (Đồng bộ từ API).`,
      'success',
    );
  };

  const handleResetDemo = () => {
    setCodes([...INITIAL_CODES]);
    setRedemptions([...INITIAL_REDEMPTIONS]);
    setLastCreatedCode(null);
    setActivatedMembers(428);
    setVoucherRedeemCount(1142);
    void checkApiHealth();
    pushToast(
      'Đã đặt lại dữ liệu Demo',
      'Khôi phục danh sách mã B2B2C và bảng đối soát E-Voucher mặc định.',
      'info',
    );
  };

  return (
    <div className="min-h-screen flex flex-col">
      <PortalHeader
        apiHealth={apiHealth}
        isCheckingHealth={isCheckingHealth}
        onRefreshHealth={() => void checkApiHealth()}
        onResetDemo={handleResetDemo}
        mobileDemoUrl={MOBILE_DEMO_URL}
      />

      <main
        id="main-content"
        className="flex-1 max-w-7xl mx-auto w-full px-4 sm:px-6 py-6 space-y-6"
      >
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
            <div className="w-10 h-10 rounded-xl bg-emeraldFit text-white flex items-center justify-center font-heading font-extrabold">
              FG
            </div>
            <div>
              <div className="text-xs text-slate-400">Đối tác thí điểm MVP #01</div>
              <div className="font-bold text-sm text-white">FitGym Fitness &amp; Yoga Q.10</div>
              <div className="text-[11px] text-emeraldFit mt-0.5 inline-flex items-center gap-1">
                <ShieldCheck className="w-3.5 h-3.5" aria-hidden="true" />
                <span>DB: {apiHealth.dbStatus}</span>
              </div>
            </div>
          </div>
        </section>

        {/* 4 KPI Cards */}
        <KpiGrid
          activatedMembers={activatedMembers}
          totalQuota={500}
          retentionRate={78.5}
          voucherRedeemCount={voucherRedeemCount}
          commissionRevenueVnd={18450000}
        />

        {/* Two-column Workspace */}
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">
          <B2bCodePanel
            codes={codes}
            lastCreatedCode={lastCreatedCode}
            onGenerateCode={handleGenerateCode}
            onCopyCode={handleCopyCode}
            onSimulateActivate={handleSimulateActivate}
          />
          <VoucherReconciliationTable redemptions={redemptions} />
        </div>
      </main>

      <ToastContainer toasts={toasts} onDismiss={dismissToast} />
    </div>
  );
}
