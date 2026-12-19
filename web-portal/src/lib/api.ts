import {
  B2bMembershipCode,
  PartnerPlanOption,
  PortalDashboardData,
  PortalSession,
  UserRole,
  VoucherCategoryApi,
  VoucherRedemptionRecord,
} from '@/types/portal';

export const API_BASE_URL =
  process.env.NEXT_PUBLIC_API_URL ?? 'http://localhost:4000/api/v1';

export const MOBILE_DEMO_URL =
  process.env.NEXT_PUBLIC_MOBILE_DEMO_URL ?? 'http://localhost:3001';

export const PARTNER_PLAN_OPTIONS: readonly PartnerPlanOption[] = [
  {
    label: 'Gói Hội Viên 3 Tháng (FitGo Premium B2B2C)',
    durationDays: 90,
  },
  {
    label: 'Gói Hội Viên 12 Tháng (VIP AI Coach B2B2C)',
    durationDays: 365,
  },
  {
    label: 'Gói Trải Nghiệm 1 Tháng (FitGo Premium B2B2C)',
    durationDays: 30,
  },
];

export class PortalApiError extends Error {
  constructor(
    public readonly statusCode: number,
    message: string,
  ) {
    super(message);
    this.name = 'PortalApiError';
  }
}

async function parseErrorMessage(response: Response): Promise<string> {
  try {
    const body = (await response.json()) as {
      message?: string | string[];
    };
    if (typeof body.message === 'string' && body.message.trim()) {
      return body.message;
    }
    if (Array.isArray(body.message) && body.message.length > 0) {
      return String(body.message[0]);
    }
  } catch {
    // Ignore non-JSON error body
  }
  if (response.status === 401) {
    return 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';
  }
  if (response.status === 403) {
    return 'Tài khoản này không có quyền truy cập Cổng Đối tác Phòng Gym.';
  }
  return `Lỗi máy chủ (HTTP ${response.status}).`;
}

async function fetchWithTimeout(
  url: string,
  options: RequestInit = {},
  timeoutMs = 5000,
): Promise<Response> {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    return await fetch(url, {
      ...options,
      signal: controller.signal,
      cache: 'no-store',
    });
  } catch {
    throw new PortalApiError(
      0,
      'Không thể kết nối tới FitGo Backend (:4000). Vui lòng kiểm tra máy chủ và thử lại.',
    );
  } finally {
    clearTimeout(timer);
  }
}

export async function checkApiHealth(): Promise<{
  online: boolean;
  dbStatus: string;
  redisStatus: string;
}> {
  const res = await fetchWithTimeout(`${API_BASE_URL}/health`, {}, 2500);
  if (!res.ok) {
    throw new PortalApiError(res.status, await parseErrorMessage(res));
  }
  const data = (await res.json()) as {
    status?: string;
    dbStatus?: string;
    redisStatus?: string;
  };
  return {
    online: data.status === 'ok',
    dbStatus: data.dbStatus ?? 'unknown',
    redisStatus: data.redisStatus ?? 'unknown',
  };
}

export async function loginPartner(
  email: string,
  password: string,
): Promise<PortalSession> {
  const res = await fetchWithTimeout(`${API_BASE_URL}/auth/login`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      email: email.trim(),
      password,
    }),
  });

  if (!res.ok) {
    throw new PortalApiError(res.status, await parseErrorMessage(res));
  }

  const data = (await res.json()) as {
    accessToken: string;
    user: {
      id: string;
      email: string;
      fullName: string;
      role: UserRole;
    };
  };

  if (data.user.role !== 'GYM_PARTNER' && data.user.role !== 'ADMIN') {
    throw new PortalApiError(
      403,
      'Tài khoản này không có quyền truy cập Cổng Đối tác Phòng Gym. Vui lòng dùng tài khoản GYM_PARTNER (partner@fitgymq10.vn).',
    );
  }

  return {
    accessToken: data.accessToken,
    user: data.user,
  };
}

export async function fetchPortalDashboard(
  token: string,
): Promise<PortalDashboardData> {
  const res = await fetchWithTimeout(`${API_BASE_URL}/portal/dashboard`, {
    headers: { Authorization: `Bearer ${token}` },
  });
  if (!res.ok) {
    throw new PortalApiError(res.status, await parseErrorMessage(res));
  }
  return (await res.json()) as PortalDashboardData;
}

export async function fetchPortalCodes(
  token: string,
): Promise<B2bMembershipCode[]> {
  const res = await fetchWithTimeout(`${API_BASE_URL}/portal/codes`, {
    headers: { Authorization: `Bearer ${token}` },
  });
  if (!res.ok) {
    throw new PortalApiError(res.status, await parseErrorMessage(res));
  }
  const data = (await res.json()) as { codes: B2bMembershipCode[] };
  return data.codes ?? [];
}

export async function createPortalCode(
  token: string,
  payload: {
    durationDays: number;
    planName: string;
    note?: string;
  },
): Promise<B2bMembershipCode> {
  const res = await fetchWithTimeout(`${API_BASE_URL}/portal/codes`, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${token}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      durationDays: payload.durationDays,
      planName: payload.planName,
      ...(payload.note?.trim() ? { note: payload.note.trim() } : {}),
    }),
  });
  if (!res.ok) {
    throw new PortalApiError(res.status, await parseErrorMessage(res));
  }
  return (await res.json()) as B2bMembershipCode;
}

export async function fetchPortalRedemptions(
  token: string,
  category?: VoucherCategoryApi,
): Promise<VoucherRedemptionRecord[]> {
  const query = category ? `?category=${encodeURIComponent(category)}` : '';
  const res = await fetchWithTimeout(
    `${API_BASE_URL}/portal/redemptions${query}`,
    {
      headers: { Authorization: `Bearer ${token}` },
    },
  );
  if (!res.ok) {
    throw new PortalApiError(res.status, await parseErrorMessage(res));
  }
  const data = (await res.json()) as {
    redemptions: VoucherRedemptionRecord[];
  };
  return data.redemptions ?? [];
}

export async function markPortalRedemptionUsed(
  token: string,
  redemptionCode: string,
): Promise<VoucherRedemptionRecord> {
  const res = await fetchWithTimeout(
    `${API_BASE_URL}/portal/redemptions/${encodeURIComponent(redemptionCode)}/use`,
    {
      method: 'PATCH',
      headers: { Authorization: `Bearer ${token}` },
    },
  );
  if (!res.ok) {
    throw new PortalApiError(res.status, await parseErrorMessage(res));
  }
  const data = (await res.json()) as {
    redemption: VoucherRedemptionRecord;
  };
  return data.redemption;
}

export async function resetDemoDatabase(): Promise<void> {
  const res = await fetchWithTimeout(
    `${API_BASE_URL}/demo/reset`,
    { method: 'POST' },
    8000,
  );
  if (!res.ok) {
    throw new PortalApiError(res.status, await parseErrorMessage(res));
  }
}
