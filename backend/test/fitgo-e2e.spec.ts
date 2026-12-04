import { INestApplication, ValidationPipe } from '@nestjs/common';
import { Test, TestingModule } from '@nestjs/testing';
import request = require('supertest');
import { AppModule } from '../src/app.module';
import { HttpExceptionFilter } from '../src/common/filters/http-exception.filter';
import { PrismaService } from '../src/prisma/prisma.service';
import { seedFitGoDatabase } from '../src/prisma/seed-data';
import { RedisService } from '../src/redis/redis.service';

describe('FitGo Backend E2E Suite', () => {
  let app: INestApplication;
  let prisma: PrismaService;
  let redis: RedisService;

  let memberToken = '';
  let partnerToken = '';
  let freshMemberToken = '';
  let vouchersCatalog: Array<{
    id: string;
    code: string;
    category: string;
    partnerName: string;
    costFitPoints: number;
    stock: number;
  }> = [];

  beforeAll(async () => {
    process.env.ENABLE_DEMO_RESET = 'true';
    process.env.DAILY_FITPOINTS_CAP = '500';

    const moduleFixture: TestingModule = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();

    app = moduleFixture.createNestApplication();
    app.setGlobalPrefix('api/v1');
    app.useGlobalPipes(
      new ValidationPipe({
        whitelist: true,
        transform: true,
        forbidNonWhitelisted: true,
      }),
    );
    app.useGlobalFilters(new HttpExceptionFilter());

    await app.init();

    prisma = app.get(PrismaService);
    redis = app.get(RedisService);

    await seedFitGoDatabase(prisma, { resetDemoState: true });
    await redis.flushFitGoNamespace();
  });

  afterAll(async () => {
    await seedFitGoDatabase(prisma, { resetDemoState: true });
    await redis.flushFitGoNamespace();
    await app.close();
  });

  it('1. GET /api/v1/health returns 200 with connected PostgreSQL and valid Redis status', async () => {
    const res = await request(app.getHttpServer())
      .get('/api/v1/health')
      .expect(200);

    expect(res.body.status).toBe('ok');
    expect(res.body.rewardUnit).toBe('FitPoints');
    expect(res.body.dbStatus).toBe('connected');
    expect(['connected', 'fallback_mode']).toContain(res.body.redisStatus);
  });

  it('2. Auth login succeeds for MEMBER & GYM_PARTNER, rejects wrong password (401), and registers new member (201)', async () => {
    const memberRes = await request(app.getHttpServer())
      .post('/api/v1/auth/login')
      .send({ email: 'member@fitgo.vn', password: 'FitGo@2026' })
      .expect(200);

    expect(memberRes.body.accessToken).toBeTruthy();
    expect(memberRes.body.user.role).toBe('MEMBER');
    expect(memberRes.body.user.membershipTier).toBe('FREE');
    expect(memberRes.body.wallet.balanceFitPoints).toBe(1250);
    memberToken = memberRes.body.accessToken;

    const partnerRes = await request(app.getHttpServer())
      .post('/api/v1/auth/login')
      .send({ email: 'partner@fitgymq10.vn', password: 'FitGo@2026' })
      .expect(200);

    expect(partnerRes.body.accessToken).toBeTruthy();
    expect(partnerRes.body.user.role).toBe('GYM_PARTNER');
    partnerToken = partnerRes.body.accessToken;

    await request(app.getHttpServer())
      .post('/api/v1/auth/login')
      .send({ email: 'member@fitgo.vn', password: 'WrongPassword123' })
      .expect(401);

    const regRes = await request(app.getHttpServer())
      .post('/api/v1/auth/register')
      .send({
        email: 'e2e.newbie@fitgo.vn',
        password: 'FitGo@2026',
        fullName: 'Hội Viên Kiểm Thử',
        medicalDisclaimerAccepted: true,
      })
      .expect(201);

    expect(regRes.body.accessToken).toBeTruthy();
    expect(regRes.body.user.role).toBe('MEMBER');
    expect(regRes.body.wallet.balanceFitPoints).toBe(0);
    freshMemberToken = regRes.body.accessToken;
  });

  it('3. RBAC blocks MEMBER from accessing GYM_PARTNER portal endpoints (403 Forbidden)', async () => {
    await request(app.getHttpServer())
      .post('/api/v1/portal/codes')
      .set('Authorization', `Bearer ${memberToken}`)
      .send({ durationDays: 90, note: 'Unauthorized attempt' })
      .expect(403);

    await request(app.getHttpServer())
      .get('/api/v1/portal/dashboard')
      .set('Authorization', `Bearer ${memberToken}`)
      .expect(403);
  });

  it('4. GYM_PARTNER creates a new B2B2C code (201) with AVAILABLE status', async () => {
    const createRes = await request(app.getHttpServer())
      .post('/api/v1/portal/codes')
      .set('Authorization', `Bearer ${partnerToken}`)
      .send({
        durationDays: 90,
        note: 'Khách hàng E2E FitGym Q.10',
      })
      .expect(201);

    expect(createRes.body.code).toMatch(/^FG-/);
    expect(createRes.body.status).toBe('AVAILABLE');

    const listRes = await request(app.getHttpServer())
      .get('/api/v1/portal/codes')
      .set('Authorization', `Bearer ${partnerToken}`)
      .expect(200);

    const found = listRes.body.codes.find(
      (c: { code: string }) => c.code === createRes.body.code,
    );
    expect(found).toBeDefined();
    expect(found.status).toBe('AVAILABLE');
  });

  it('5. MEMBER gets 404 on invalid code, and activates FITGOGYM26 (200) -> PREMIUM_B2B2C + welcome bonus', async () => {
    await request(app.getHttpServer())
      .post('/api/v1/b2b2c/activate')
      .set('Authorization', `Bearer ${memberToken}`)
      .send({ code: 'INVALID-CODE-999' })
      .expect(404);

    const activateRes = await request(app.getHttpServer())
      .post('/api/v1/b2b2c/activate')
      .set('Authorization', `Bearer ${memberToken}`)
      .send({ code: 'FITGOGYM26' })
      .expect(200);

    expect(activateRes.body.membershipTier).toBe('PREMIUM_B2B2C');
    expect(activateRes.body.activatedCode).toBe('FITGOGYM26');
    expect(activateRes.body.gymPartner.name).toBe('FitGym Q.10');
    expect(activateRes.body.welcomeBonusFitPoints).toBe(100);
    expect(activateRes.body.wallet.balanceFitPoints).toBe(1350);

    const portalCodesRes = await request(app.getHttpServer())
      .get('/api/v1/portal/codes')
      .set('Authorization', `Bearer ${partnerToken}`)
      .expect(200);

    const fitCode = portalCodesRes.body.codes.find(
      (c: { code: string }) => c.code === 'FITGOGYM26',
    );
    expect(fitCode.status).toBe('ACTIVATED');
    expect(fitCode.activatedBy.email).toBe('member@fitgo.vn');
  });

  it('6. Reusing already activated code FITGOGYM26 returns 409 Conflict', async () => {
    await request(app.getHttpServer())
      .post('/api/v1/b2b2c/activate')
      .set('Authorization', `Bearer ${freshMemberToken}`)
      .send({ code: 'FITGOGYM26' })
      .expect(409);
  });

  it('7. Workouts reject video payloads (400) and record valid Edge AI telemetry + FitPoints', async () => {
    // Privacy gate: reject non-whitelisted video field
    await request(app.getHttpServer())
      .post('/api/v1/workouts/sessions')
      .set('Authorization', `Bearer ${freshMemberToken}`)
      .send({
        durationSec: 120,
        videoBase64: 'data:video/mp4;base64,AAAA',
        aiLogs: [
          {
            exerciseCode: 'SQUAT',
            repCount: 10,
            accuracyScore: 95,
            postureErrors: [],
          },
        ],
      })
      .expect(400);

    const planRes = await request(app.getHttpServer())
      .get('/api/v1/workouts/today-plan')
      .set('Authorization', `Bearer ${freshMemberToken}`)
      .expect(200);
    expect(planRes.body.isSamplePlan).toBe(true);
    expect(planRes.body.exercises.length).toBe(4);

    // freshMember is FREE tier (1x multiplier): 10 reps * 10 pts/rep = 100 FitPoints
    const sessionRes = await request(app.getHttpServer())
      .post('/api/v1/workouts/sessions')
      .set('Authorization', `Bearer ${freshMemberToken}`)
      .send({
        title: 'Buổi tập Squat đầu tiên',
        durationSec: 150,
        isSamplePlan: true,
        aiLogs: [
          {
            exerciseCode: 'SQUAT',
            repCount: 10,
            accuracyScore: 96.0,
            postureErrors: ['HIP_TOO_HIGH_REP_4'],
            avgInferenceMs: 25,
            clientPlatform: 'flutter-web',
          },
        ],
      })
      .expect(201);

    expect(sessionRes.body.pointsAwarded).toBe(100);
    expect(sessionRes.body.capped).toBe(false);
    expect(sessionRes.body.dailyEarned).toBe(100);
    expect(sessionRes.body.wallet.balanceFitPoints).toBe(100);

    const txRes = await request(app.getHttpServer())
      .get('/api/v1/wallet/transactions')
      .set('Authorization', `Bearer ${freshMemberToken}`)
      .expect(200);

    expect(txRes.body.transactions[0].type).toBe('WORKOUT_REWARD');
    expect(txRes.body.transactions[0].amount).toBe(100);
  });

  it('8. Daily Cap enforces max 500 FitPoints/day across consecutive workout sessions', async () => {
    // freshMember already earned 100 today; next session tries 50 reps * 10 = 500 -> capped at 400
    const secondRes = await request(app.getHttpServer())
      .post('/api/v1/workouts/sessions')
      .set('Authorization', `Bearer ${freshMemberToken}`)
      .send({
        title: 'Buổi tập Squat cường độ cao',
        durationSec: 300,
        aiLogs: [
          {
            exerciseCode: 'SQUAT',
            repCount: 50,
            accuracyScore: 94.0,
            postureErrors: [],
            avgInferenceMs: 24,
          },
        ],
      })
      .expect(201);

    expect(secondRes.body.rawPoints).toBe(500);
    expect(secondRes.body.pointsAwarded).toBe(400);
    expect(secondRes.body.capped).toBe(true);
    expect(secondRes.body.dailyEarned).toBe(500);
    expect(secondRes.body.dailyCap).toBe(500);
    expect(secondRes.body.remainingDailyCap).toBe(0);
    expect(secondRes.body.wallet.balanceFitPoints).toBe(500);

    // Third session in the same day saves history/AI log but awards 0 FitPoints
    const thirdRes = await request(app.getHttpServer())
      .post('/api/v1/workouts/sessions')
      .set('Authorization', `Bearer ${freshMemberToken}`)
      .send({
        title: 'Buổi tập vượt trần ngày',
        durationSec: 120,
        aiLogs: [
          {
            exerciseCode: 'PUSHUP',
            repCount: 10,
            accuracyScore: 95.0,
            postureErrors: [],
          },
        ],
      })
      .expect(201);

    expect(thirdRes.body.pointsAwarded).toBe(0);
    expect(thirdRes.body.capped).toBe(true);
    expect(thirdRes.body.dailyEarned).toBe(500);
    expect(thirdRes.body.wallet.balanceFitPoints).toBe(500);
  });

  it('9. Voucher catalog lists 8 vouchers across 3 groups and preview calculates Before -> After without deducting', async () => {
    const allRes = await request(app.getHttpServer())
      .get('/api/v1/vouchers')
      .expect(200);
    expect(allRes.body.vouchers).toHaveLength(8);
    vouchersCatalog = allRes.body.vouchers;

    const fnbRes = await request(app.getHttpServer())
      .get('/api/v1/vouchers?category=F_AND_B')
      .expect(200);
    expect(fnbRes.body.vouchers).toHaveLength(4);

    const phucLong = vouchersCatalog.find((v) => v.code === 'v-phuclong')!;
    const previewRes = await request(app.getHttpServer())
      .post(`/api/v1/vouchers/${phucLong.id}/preview`)
      .set('Authorization', `Bearer ${memberToken}`)
      .expect(200);

    expect(previewRes.body.balanceBefore).toBe(1350);
    expect(previewRes.body.costFitPoints).toBe(400);
    expect(previewRes.body.balanceAfter).toBe(950);
    expect(previewRes.body.canRedeem).toBe(true);

    // Confirm balance did not change after preview
    const walletRes = await request(app.getHttpServer())
      .get('/api/v1/wallet')
      .set('Authorization', `Bearer ${memberToken}`)
      .expect(200);
    expect(walletRes.body.balanceFitPoints).toBe(1350);
  });

  it('10. Redeeming voucher atomically deducts points, decrements stock, issues QR, and syncs to /vouchers/my & /portal/redemptions', async () => {
    const phucLong = vouchersCatalog.find((v) => v.code === 'v-phuclong')!;
    const initialStock = phucLong.stock;

    const redeemRes = await request(app.getHttpServer())
      .post(`/api/v1/vouchers/${phucLong.id}/redeem`)
      .set('Authorization', `Bearer ${memberToken}`)
      .expect(201);

    expect(redeemRes.body.balanceBefore).toBe(1350);
    expect(redeemRes.body.costFitPoints).toBe(400);
    expect(redeemRes.body.balanceAfter).toBe(950);
    expect(redeemRes.body.redemptionCode).toMatch(/^FG-/);
    expect(redeemRes.body.qrPayload).toContain(redeemRes.body.redemptionCode);

    const myRes = await request(app.getHttpServer())
      .get('/api/v1/vouchers/my')
      .set('Authorization', `Bearer ${memberToken}`)
      .expect(200);
    expect(
      myRes.body.redemptions.some(
        (r: { redemptionCode: string }) =>
          r.redemptionCode === redeemRes.body.redemptionCode,
      ),
    ).toBe(true);

    const portalRedemptionsRes = await request(app.getHttpServer())
      .get('/api/v1/portal/redemptions')
      .set('Authorization', `Bearer ${partnerToken}`)
      .expect(200);
    expect(
      portalRedemptionsRes.body.redemptions.some(
        (r: { redemptionCode: string }) =>
          r.redemptionCode === redeemRes.body.redemptionCode,
      ),
    ).toBe(true);

    const afterVouchersRes = await request(app.getHttpServer())
      .get('/api/v1/vouchers')
      .expect(200);
    const updatedPhucLong = afterVouchersRes.body.vouchers.find(
      (v: { id: string }) => v.id === phucLong.id,
    );
    expect(updatedPhucLong.stock).toBe(initialStock - 1);
  });

  it('11. Insufficient balance voucher redemption returns 400 Bad Request without altering wallet', async () => {
    // freshMember currently has 500 FitPoints; WheyStore VN costs 800 FitPoints
    const wheyStore = vouchersCatalog.find((v) => v.code === 'v-wheystore')!;

    await request(app.getHttpServer())
      .post(`/api/v1/vouchers/${wheyStore.id}/redeem`)
      .set('Authorization', `Bearer ${freshMemberToken}`)
      .expect(400);

    const walletRes = await request(app.getHttpServer())
      .get('/api/v1/wallet')
      .set('Authorization', `Bearer ${freshMemberToken}`)
      .expect(200);
    expect(walletRes.body.balanceFitPoints).toBe(500);
  });

  it('12. Concurrency Double-Spend Protection: 2 simultaneous redeems when balance covers only 1 -> exactly 1x 201 and 1x 400', async () => {
    // memberToken currently has 950 FitPoints; WheyStore VN costs 800 FitPoints (enough for 1, NOT 2)
    const wheyStore = vouchersCatalog.find((v) => v.code === 'v-wheystore')!;
    const stockBefore = (
      await prisma.voucher.findUnique({ where: { id: wheyStore.id } })
    )!.stock;

    const [resA, resB] = await Promise.all([
      request(app.getHttpServer())
        .post(`/api/v1/vouchers/${wheyStore.id}/redeem`)
        .set('Authorization', `Bearer ${memberToken}`),
      request(app.getHttpServer())
        .post(`/api/v1/vouchers/${wheyStore.id}/redeem`)
        .set('Authorization', `Bearer ${memberToken}`),
    ]);

    const statuses = [resA.status, resB.status].sort((a, b) => a - b);
    expect(statuses).toEqual([201, 400]);

    const walletRes = await request(app.getHttpServer())
      .get('/api/v1/wallet')
      .set('Authorization', `Bearer ${memberToken}`)
      .expect(200);
    expect(walletRes.body.balanceFitPoints).toBe(150);
    expect(walletRes.body.balanceFitPoints).toBeGreaterThanOrEqual(0);

    const stockAfter = (
      await prisma.voucher.findUnique({ where: { id: wheyStore.id } })
    )!.stock;
    expect(stockAfter).toBe(stockBefore - 1);
  });

  it('13. Leaderboard, B2C Plans, Mock Checkout & Demo Reset work end-to-end', async () => {
    const lbRes = await request(app.getHttpServer())
      .get('/api/v1/workouts/leaderboard')
      .set('Authorization', `Bearer ${memberToken}`)
      .expect(200);
    expect(lbRes.body.entries.length).toBeGreaterThanOrEqual(4);
    expect(
      lbRes.body.entries.some((e: { isCurrentUser: boolean }) => e.isCurrentUser),
    ).toBe(true);

    const plansRes = await request(app.getHttpServer())
      .get('/api/v1/subscriptions/plans')
      .expect(200);
    expect(plansRes.body.plans.map((p: { amountVnd: number }) => p.amountVnd)).toEqual([
      79000, 199000, 599000,
    ]);

    const checkoutRes = await request(app.getHttpServer())
      .post('/api/v1/subscriptions/checkout-mock')
      .set('Authorization', `Bearer ${freshMemberToken}`)
      .send({ planCode: 'MONTHLY_79K', paymentProvider: 'MOMO' })
      .expect(201);
    expect(checkoutRes.body.membershipTier).toBe('PREMIUM_B2C');
    expect(checkoutRes.body.order.amountVnd).toBe(79000);

    const resetRes = await request(app.getHttpServer())
      .post('/api/v1/demo/reset')
      .expect(200);
    expect(resetRes.body.reset).toBe(true);
    expect(resetRes.body.summary.vouchersCount).toBe(8);
  });

  it('14. Validation & Concurrency hardening: invalid portal query enum (400), duplicate register (409), implausible telemetry (400), concurrent B2B2C claim (200 + 409)', async () => {
    await request(app.getHttpServer())
      .get('/api/v1/portal/codes?status=INVALID_ENUM')
      .set('Authorization', `Bearer ${partnerToken}`)
      .expect(400);

    await request(app.getHttpServer())
      .post('/api/v1/auth/register')
      .send({
        email: 'member@fitgo.vn',
        password: 'FitGo@2026',
        fullName: 'Duplicate User',
      })
      .expect(409);

    await request(app.getHttpServer())
      .post('/api/v1/workouts/sessions')
      .set('Authorization', `Bearer ${memberToken}`)
      .send({
        durationSec: 1,
        aiLogs: [
          {
            exerciseCode: 'SQUAT',
            repCount: 500,
            accuracyScore: 99,
            postureErrors: [],
          },
        ],
      })
      .expect(400);

    const peerUserLogin = await request(app.getHttpServer())
      .post('/api/v1/auth/login')
      .send({ email: 'phat.vo@fitgo.vn', password: 'FitGo@2026' })
      .expect(200);
    const peerToken = peerUserLogin.body.accessToken;

    const [actA, actB] = await Promise.all([
      request(app.getHttpServer())
        .post('/api/v1/b2b2c/activate')
        .set('Authorization', `Bearer ${memberToken}`)
        .send({ code: 'FITGO-Q10-002' }),
      request(app.getHttpServer())
        .post('/api/v1/b2b2c/activate')
        .set('Authorization', `Bearer ${peerToken}`)
        .send({ code: 'FITGO-Q10-002' }),
    ]);
    expect([actA.status, actB.status].sort((a, b) => a - b)).toEqual([200, 409]);
  });
});
