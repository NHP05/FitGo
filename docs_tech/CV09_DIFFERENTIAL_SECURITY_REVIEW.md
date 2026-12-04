# FitGo (CV09) — Differential Security & Architecture Review Report

> **Scope:** Security-focused differential review comparing `CV08` baseline (`514ddab`) against the `CV09` PostgreSQL + Prisma + Redis + NestJS implementation across `auth`, `b2b2c`, `subscriptions`, `workouts`, `wallet`, `vouchers`, `portal`, `demo`, and `redis`.  
> **Codebase Size:** MEDIUM (~38 files in `backend/src/` and `backend/prisma/`) — Focused & Deep analysis on HIGH-RISK value-transfer, auth, concurrency, and privacy boundaries.

---

## 1. Baseline Security Invariants Verified

| Invariant | Mechanism | Verified Location |
| :--- | :--- | :--- |
| **Non-negative `FitPoints` & `Voucher.stock`** | PostgreSQL `CHECK` constraints (`>= 0`, `> 0`) + `SELECT ... FOR UPDATE` inside `prisma.$transaction` | `backend/prisma/migrations/20261204060140_init_fitgo_schema/migration.sql`, `vouchers.service.ts` |
| **Anti-Double-Spend & Deadlock Safety** | Consistent lock acquisition order (`wallets` → `vouchers`); atomic conditional claim (`updateMany` where `status = AVAILABLE`) on `membership_codes` | `vouchers.service.ts`, `b2b2c.service.ts` |
| **Daily Cap Enforcement (`500 FitPoints/day`)** | `wallets` row locked `FOR UPDATE` prior to aggregating today's `WORKOUT_REWARD` rows from `wallet_transactions` in `Asia/Ho_Chi_Minh` (`UTC+7`) | `workouts.service.ts`, `fitgo.constants.ts` |
| **Edge AI Privacy Boundary (`Luật 91/2025/QH15`)** | Zero video/image columns in `ai_logs`; `forbidNonWhitelisted: true` rejects media properties; service regex rejects `data:image/` & `data:video/` | `schema.prisma`, `main.ts`, `workouts.service.ts` |
| **RBAC Separation (`MEMBER` vs `GYM_PARTNER`)** | `RegisterDto` hardcodes `UserRole.MEMBER`; `PortalController` guarded by `JwtAuthGuard` + `RolesGuard` scoped strictly to partner's `gymPartnerId` | `auth.service.ts`, `portal.controller.ts`, `portal.service.ts` |
| **Graceful Redis Fallback** | Non-blocking client reconnect, `SCAN` cleanup, and in-memory TTL fallback + PostgreSQL authoritative ledger | `redis.service.ts`, `health.service.ts` |

---

## 2. Differential Findings & Applied Remediations

| ID | Severity | Finding | Remediation Applied & Verified |
| :--- | :--- | :--- | :--- |
| **SEC-01** | High | Unhandled Prisma errors (`P2002` duplicate email/code race, `PrismaClientValidationError` on invalid query enum in `PortalController`) leaked `500 Internal Server Error` | Added `@IsEnum` query DTOs (`ListPortalCodesQueryDto`, `ListPortalRedemptionsQueryDto`) and mapped `P2002` → `409`, `P2025` → `404`, `PrismaClientValidationError` → `400` in `HttpExceptionFilter` (E2E Test #14 verified). |
| **SEC-02** | High | Expired `membershipExpiresAt` still received `2x` FitPoints multiplier and premium benefits | Added `getEffectiveMembershipTier()` comparing `membershipExpiresAt <= now`; integrated in `AuthService` and `WorkoutsService`. |
| **SEC-03** | High | Concurrent `b2b2c/activate` could overwrite `membershipExpiresAt` or accept codes from `SUSPENDED` gyms | Added `GymPartnerStatus.ACTIVE` guard, `SELECT ... FOR UPDATE` on `users` inside `b2b2c.service.ts`, and dual-gym leaderboard cache invalidation (E2E Test #14 verified). |
| **SEC-04** | High | `JWT_SECRET` fell back silently to a dev string even if `NODE_ENV === 'production'` | Added `resolveJwtSecret()` failing fast at startup in production when `JWT_SECRET` is unset or default. |
| **SEC-05** | Medium | Missing anti-spam rate limit and rep/duration plausibility check on `POST /workouts/sessions` | Added Redis rate counter (`max 30/min` → `429`) and physical plausibility guard rejecting forged bursts like `500` reps in `1s` (E2E Test #14 verified `400`). |
| **SEC-06** | Medium | Host-local timezone shifted Daily Cap midnight away from `00:00` ICT (`UTC+7`) on UTC servers | Updated `getStartOfCurrentDay()` and `getCurrentDateKey()` to compute explicit `UTC+7` (`Asia/Ho_Chi_Minh`) boundaries. |
| **SEC-07** | Medium | `RedisService` remained stuck in `'end'` state if Redis booted late; `flushFitGoNamespace` used blocking `KEYS` | Updated `pingCheck()` to re-initialize closed clients cleanly and replaced `KEYS` with cursor-based `SCAN`. |
| **SEC-08** | Low | `getLeaderboard` loaded all `ai_logs` rows into JS memory and silently fell back on invalid `?gymPartnerId` | Switched to SQL `prisma.aiLog.groupBy` `_avg` aggregation and explicit `404 Not Found` on unknown `gymPartnerId`. |

---

## 3. Residual Risk & Production Deployment Checklist

- **Environment Variables:** In production (`CV25` / Deploy), set a strong `JWT_SECRET` (`>= 32` random bytes) and set `ENABLE_DEMO_RESET=false` to disable `POST /api/v1/demo/reset`.
- **Rate Limiting Scope:** Currently workout submission rate-limiting is implemented per-user via `RedisService.incrementRateCounter`; reverse proxy / API Gateway (`Nginx` / `Cloudflare`) should still enforce IP-level rate limiting on `/auth/login` and `/auth/register`.
- **Final Verification:** Re-ran `npm run build` (0 errors), `npm test` (1/1 passed), and `npm run test:e2e` (14/14 passed) after all remediations above.
