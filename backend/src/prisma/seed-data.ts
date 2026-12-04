import {
  ExperienceLevel,
  GymPartnerStatus,
  GymPartnerTier,
  MembershipCodeStatus,
  MembershipTier,
  PrismaClient,
  UserRole,
  VoucherCategory,
  VoucherRedemptionStatus,
  WalletTransactionType,
  WorkoutSessionStatus,
} from '@prisma/client';
import * as bcrypt from 'bcryptjs';

export interface SeedSummary {
  gymsCount: number;
  usersCount: number;
  codesCount: number;
  exercisesCount: number;
  vouchersCount: number;
  demoAccounts: {
    memberEmail: string;
    partnerEmail: string;
    activationCode: string;
  };
}

export async function seedFitGoDatabase(
  prisma: PrismaClient,
  options: { resetDemoState?: boolean } = {},
): Promise<SeedSummary> {
  const resetDemoState = options.resetDemoState ?? false;

  if (resetDemoState) {
    await prisma.$transaction([
      prisma.voucherRedemption.deleteMany(),
      prisma.walletTransaction.deleteMany(),
      prisma.aiLog.deleteMany(),
      prisma.workoutSession.deleteMany(),
      prisma.subscriptionOrder.deleteMany(),
      prisma.membershipCode.deleteMany(),
      prisma.wallet.deleteMany(),
      prisma.gymPartner.deleteMany(),
      prisma.user.deleteMany(),
      prisma.exercise.deleteMany(),
      prisma.voucher.deleteMany(),
    ]);
  }

  const passwordHash = await bcrypt.hash('FitGo@2026', 10);
  const now = new Date();
  const oneDayAgo = new Date(now.getTime() - 24 * 60 * 60 * 1000);
  const twoDaysAgo = new Date(now.getTime() - 2 * 24 * 60 * 60 * 1000);
  const expiresNextYear = new Date('2027-12-31T23:59:59.000Z');

  // 1. Partner manager & Gyms
  const partnerUser = await prisma.user.upsert({
    where: { email: 'partner@fitgymq10.vn' },
    update: {
      fullName: 'Trần Hoàng Nam',
      passwordHash,
      role: UserRole.GYM_PARTNER,
      isActive: true,
    },
    create: {
      id: 'seed-user-partner-q10',
      email: 'partner@fitgymq10.vn',
      passwordHash,
      fullName: 'Trần Hoàng Nam',
      role: UserRole.GYM_PARTNER,
      membershipTier: MembershipTier.PREMIUM_B2B2C,
      medicalDisclaimerAccepted: true,
      medicalDisclaimerAcceptedAt: twoDaysAgo,
      profileCompleted: true,
    },
  });

  const fitGymQ10 = await prisma.gymPartner.upsert({
    where: { codePrefix: 'FITGYMQ10' },
    update: {
      ownerUserId: partnerUser.id,
      name: 'FitGym Q.10',
      address: '268 Lý Thường Kiệt, P.14, Quận 10, TP.HCM',
      district: 'Quận 10',
      partnerTier: GymPartnerTier.PILOT,
      memberQuota: 500,
      status: GymPartnerStatus.ACTIVE,
    },
    create: {
      id: 'seed-gym-fitgym-q10',
      ownerUserId: partnerUser.id,
      codePrefix: 'FITGYMQ10',
      name: 'FitGym Q.10',
      address: '268 Lý Thường Kiệt, P.14, Quận 10, TP.HCM',
      district: 'Quận 10',
      partnerTier: GymPartnerTier.PILOT,
      memberQuota: 500,
      status: GymPartnerStatus.ACTIVE,
    },
  });

  await prisma.gymPartner.upsert({
    where: { codePrefix: 'IRONCOREQ3' },
    update: {
      name: 'IronCore Studio Q.3',
      address: '112 Võ Văn Tần, P.6, Quận 3, TP.HCM',
      district: 'Quận 3',
      partnerTier: GymPartnerTier.STANDARD,
      memberQuota: 300,
      status: GymPartnerStatus.ACTIVE,
    },
    create: {
      id: 'seed-gym-ironcore-q3',
      codePrefix: 'IRONCOREQ3',
      name: 'IronCore Studio Q.3',
      address: '112 Võ Văn Tần, P.6, Quận 3, TP.HCM',
      district: 'Quận 3',
      partnerTier: GymPartnerTier.STANDARD,
      memberQuota: 300,
      status: GymPartnerStatus.ACTIVE,
    },
  });

  // 2. Primary Demo Member & Leaderboard Members
  const primaryMember = await prisma.user.upsert({
    where: { email: 'member@fitgo.vn' },
    update: resetDemoState
      ? {
          fullName: 'Nguyễn Minh Khôi',
          passwordHash,
          role: UserRole.MEMBER,
          membershipTier: MembershipTier.FREE,
          membershipExpiresAt: null,
          homeGymId: fitGymQ10.id,
          streakDays: 6,
          longestStreak: 6,
          lastWorkoutDate: oneDayAgo,
          fitnessGoal: 'Giảm mỡ & Tăng cơ bền vững',
          experienceLevel: ExperienceLevel.BEGINNER,
          sessionsPerWeek: 3,
          medicalDisclaimerAccepted: true,
          medicalDisclaimerAcceptedAt: twoDaysAgo,
          profileCompleted: false,
        }
      : {},
    create: {
      id: 'seed-user-member-main',
      email: 'member@fitgo.vn',
      passwordHash,
      fullName: 'Nguyễn Minh Khôi',
      role: UserRole.MEMBER,
      membershipTier: MembershipTier.FREE,
      homeGymId: fitGymQ10.id,
      streakDays: 6,
      longestStreak: 6,
      lastWorkoutDate: oneDayAgo,
      fitnessGoal: 'Giảm mỡ & Tăng cơ bền vững',
      experienceLevel: ExperienceLevel.BEGINNER,
      sessionsPerWeek: 3,
      heightCm: 172,
      weightKg: 68.5,
      medicalDisclaimerAccepted: true,
      medicalDisclaimerAcceptedAt: twoDaysAgo,
      profileCompleted: false,
    },
  });

  await prisma.wallet.upsert({
    where: { userId: primaryMember.id },
    update: resetDemoState
      ? {
          balanceFitPoints: 1250,
          lifetimeEarned: 1250,
          lifetimeSpent: 0,
        }
      : {},
    create: {
      id: 'seed-wallet-member-main',
      userId: primaryMember.id,
      balanceFitPoints: 1250,
      lifetimeEarned: 1250,
      lifetimeSpent: 0,
    },
  });

  const peerMembersSeed = [
    {
      id: 'seed-user-member-ngoc',
      email: 'ngoc.tran@fitgo.vn',
      fullName: 'Trần Bảo Ngọc',
      tier: MembershipTier.PREMIUM_B2B2C,
      streakDays: 14,
      balance: 2480,
      lifetimeEarned: 2880,
      lifetimeSpent: 400,
    },
    {
      id: 'seed-user-member-nam',
      email: 'nam.le@fitgo.vn',
      fullName: 'Lê Hoàng Nam',
      tier: MembershipTier.PREMIUM_B2B2C,
      streakDays: 9,
      balance: 1820,
      lifetimeEarned: 2270,
      lifetimeSpent: 450,
    },
    {
      id: 'seed-user-member-han',
      email: 'han.pham@fitgo.vn',
      fullName: 'Phạm Gia Hân',
      tier: MembershipTier.PREMIUM_B2C,
      streakDays: 5,
      balance: 940,
      lifetimeEarned: 1640,
      lifetimeSpent: 700,
    },
    {
      id: 'seed-user-member-phat',
      email: 'phat.vo@fitgo.vn',
      fullName: 'Võ Tấn Phát',
      tier: MembershipTier.FREE,
      streakDays: 3,
      balance: 620,
      lifetimeEarned: 620,
      lifetimeSpent: 0,
    },
  ];

  const createdPeers: Record<string, string> = {};
  for (const peer of peerMembersSeed) {
    const u = await prisma.user.upsert({
      where: { email: peer.email },
      update: {},
      create: {
        id: peer.id,
        email: peer.email,
        passwordHash,
        fullName: peer.fullName,
        role: UserRole.MEMBER,
        membershipTier: peer.tier,
        membershipExpiresAt:
          peer.tier !== MembershipTier.FREE ? expiresNextYear : null,
        homeGymId: fitGymQ10.id,
        streakDays: peer.streakDays,
        longestStreak: peer.streakDays,
        lastWorkoutDate: oneDayAgo,
        fitnessGoal: 'Duy trì kỷ luật tập luyện hằng tuần',
        experienceLevel: ExperienceLevel.INTERMEDIATE,
        sessionsPerWeek: 4,
        medicalDisclaimerAccepted: true,
        medicalDisclaimerAcceptedAt: twoDaysAgo,
        profileCompleted: true,
      },
    });
    createdPeers[peer.email] = u.id;

    await prisma.wallet.upsert({
      where: { userId: u.id },
      update: {},
      create: {
        userId: u.id,
        balanceFitPoints: peer.balance,
        lifetimeEarned: peer.lifetimeEarned,
        lifetimeSpent: peer.lifetimeSpent,
      },
    });
  }

  // 3. B2B2C Membership Codes
  const ngocId = createdPeers['ngoc.tran@fitgo.vn'];
  const membershipCodesSeed = [
    {
      code: 'FITGOGYM26',
      gymPartnerId: fitGymQ10.id,
      planName: 'Gói Hội Viên 3 Tháng (FitGo Premium B2B2C)',
      durationDays: 90,
      bonusFitPoints: 100,
      status: MembershipCodeStatus.AVAILABLE,
      note: 'Mã khai trương thí điểm tại quầy lễ tân FitGym Q.10',
      activatedByUserId: null,
      activatedAt: null,
      expiresAt: expiresNextYear,
    },
    {
      code: 'FITGO-Q10-001',
      gymPartnerId: fitGymQ10.id,
      planName: 'Gói Hội Viên 3 Tháng (FitGo Premium B2B2C)',
      durationDays: 90,
      bonusFitPoints: 100,
      status: MembershipCodeStatus.ACTIVATED,
      note: 'Trần Bảo Ngọc - Thẻ hội viên #042',
      activatedByUserId: ngocId,
      activatedAt: twoDaysAgo,
      expiresAt: expiresNextYear,
    },
    {
      code: 'FITGO-Q10-002',
      gymPartnerId: fitGymQ10.id,
      planName: 'Gói Hội Viên 3 Tháng (FitGo Premium B2B2C)',
      durationDays: 90,
      bonusFitPoints: 100,
      status: MembershipCodeStatus.AVAILABLE,
      note: 'Quầy lễ tân FitGym Q.10 - Lô #02',
      activatedByUserId: null,
      activatedAt: null,
      expiresAt: expiresNextYear,
    },
    {
      code: 'FITGO-Q10-003',
      gymPartnerId: fitGymQ10.id,
      planName: 'Gói Hội Viên 12 Tháng (FitGo Premium B2B2C)',
      durationDays: 365,
      bonusFitPoints: 100,
      status: MembershipCodeStatus.AVAILABLE,
      note: 'Quầy lễ tân FitGym Q.10 - Lô #03',
      activatedByUserId: null,
      activatedAt: null,
      expiresAt: expiresNextYear,
    },
  ];

  for (const item of membershipCodesSeed) {
    await prisma.membershipCode.upsert({
      where: { code: item.code },
      update: resetDemoState
        ? {
            status: item.status,
            activatedByUserId: item.activatedByUserId,
            activatedAt: item.activatedAt,
            note: item.note,
          }
        : {},
      create: item,
    });
  }

  // 4. Four AI Exercises (SQUAT, PUSHUP, PLANK, LUNGE)
  const exercisesSeed = [
    {
      code: 'SQUAT',
      name: 'Bodyweight Squat',
      targetMuscles: 'Đùi trước, Đùi sau & Mông',
      difficulty: ExperienceLevel.BEGINNER,
      prescription: '3 hiệp × 12 lần',
      targetReps: 12,
      pointsPerRep: 10,
      baseRewardPoints: 40,
      guideSummary: 'Đặt máy ngang hông cách 1,5–2m, góc nghiêng 45°.',
      safetyNote:
        'Giữ lưng thẳng tự nhiên, gối mở nhẹ theo hướng mũi chân, không đổ sập đầu gối vào trong.',
      sortOrder: 1,
    },
    {
      code: 'PUSHUP',
      name: 'Standard Push-up',
      targetMuscles: 'Ngực, Vai trước & Tay sau',
      difficulty: ExperienceLevel.BEGINNER,
      prescription: '3 hiệp × 10 lần',
      targetReps: 10,
      pointsPerRep: 12,
      baseRewardPoints: 40,
      guideSummary: 'Đặt máy ngang thân người trên sàn để bắt trọn góc khuỷu tay.',
      safetyNote:
        'Siết cơ bụng, giữ vai – hông – cổ chân thành một đường thẳng; không võng thắt lưng.',
      sortOrder: 2,
    },
    {
      code: 'PLANK',
      name: 'Forearm Plank',
      targetMuscles: 'Cơ bụng lõi (Core) & Lưng dưới',
      difficulty: ExperienceLevel.BEGINNER,
      prescription: '3 hiệp × 45 giây',
      targetReps: 45,
      pointsPerRep: 2,
      baseRewardPoints: 50,
      guideSummary: 'Đặt máy ngang hông để đo độ thẳng hàng Vai – Hông – Cổ chân.',
      safetyNote:
        'Không hạ hông quá thấp hoặc đẩy mông quá cao; duy trì nhịp thở đều.',
      sortOrder: 3,
    },
    {
      code: 'LUNGE',
      name: 'Forward Lunge',
      targetMuscles: 'Đùi trước, Mông & Thăng bằng',
      difficulty: ExperienceLevel.INTERMEDIATE,
      prescription: '3 hiệp × 10 lần/chân',
      targetReps: 10,
      pointsPerRep: 12,
      baseRewardPoints: 45,
      guideSummary: 'Đặt máy chếch 45° phía trước để theo dõi độ gập gối 90°.',
      safetyNote:
        'Giữ thân trên thẳng đứng, gối trước không vượt quá mũi chân quá mức.',
      sortOrder: 4,
    },
  ];

  const exerciseMap: Record<string, string> = {};
  for (const ex of exercisesSeed) {
    const createdEx = await prisma.exercise.upsert({
      where: { code: ex.code },
      update: ex,
      create: ex,
    });
    exerciseMap[ex.code] = createdEx.id;
  }

  // 5. Historical Workout Sessions & AI Logs for Demo Member (dated yesterday & 2 days ago so today's Daily Cap starts at 0/500)
  const existingDemoSessions = await prisma.workoutSession.count({
    where: { userId: primaryMember.id },
  });

  if (existingDemoSessions === 0) {
    const session1 = await prisma.workoutSession.create({
      data: {
        id: 'seed-session-member-1',
        userId: primaryMember.id,
        gymPartnerId: fitGymQ10.id,
        title: 'Buổi tập Toàn thân Cơ bản #1',
        durationSec: 420,
        totalReps: 22,
        fitPointsEarned: 240,
        isSamplePlan: true,
        status: WorkoutSessionStatus.COMPLETED,
        startedAt: twoDaysAgo,
        completedAt: twoDaysAgo,
        aiLogs: {
          create: [
            {
              userId: primaryMember.id,
              exerciseId: exerciseMap['SQUAT'],
              exerciseCode: 'SQUAT',
              repCount: 12,
              accuracyScore: 95.5,
              postureErrors: ['SLIGHT_KNEE_INWARD_REP_9'],
              avgInferenceMs: 26,
              clientPlatform: 'flutter-web',
              createdAt: twoDaysAgo,
            },
            {
              userId: primaryMember.id,
              exerciseId: exerciseMap['PUSHUP'],
              exerciseCode: 'PUSHUP',
              repCount: 10,
              accuracyScore: 92.0,
              postureErrors: [],
              avgInferenceMs: 29,
              clientPlatform: 'flutter-web',
              createdAt: twoDaysAgo,
            },
          ],
        },
      },
    });

    const session2 = await prisma.workoutSession.create({
      data: {
        id: 'seed-session-member-2',
        userId: primaryMember.id,
        gymPartnerId: fitGymQ10.id,
        title: 'Buổi tập Sức bền & Core #2',
        durationSec: 360,
        totalReps: 55,
        fitPointsEarned: 210,
        isSamplePlan: true,
        status: WorkoutSessionStatus.COMPLETED,
        startedAt: oneDayAgo,
        completedAt: oneDayAgo,
        aiLogs: {
          create: [
            {
              userId: primaryMember.id,
              exerciseId: exerciseMap['PLANK'],
              exerciseCode: 'PLANK',
              repCount: 45,
              accuracyScore: 96.0,
              postureErrors: [],
              avgInferenceMs: 24,
              clientPlatform: 'flutter-web',
              createdAt: oneDayAgo,
            },
            {
              userId: primaryMember.id,
              exerciseId: exerciseMap['LUNGE'],
              exerciseCode: 'LUNGE',
              repCount: 10,
              accuracyScore: 90.5,
              postureErrors: ['TORSO_LEAN_REP_7'],
              avgInferenceMs: 27,
              clientPlatform: 'flutter-web',
              createdAt: oneDayAgo,
            },
          ],
        },
      },
    });

    const memberWallet = await prisma.wallet.findUnique({
      where: { userId: primaryMember.id },
    });

    if (memberWallet) {
      const existingTxCount = await prisma.walletTransaction.count({
        where: { walletId: memberWallet.id },
      });
      if (existingTxCount === 0) {
        await prisma.walletTransaction.createMany({
          data: [
            {
              walletId: memberWallet.id,
              type: WalletTransactionType.STREAK_BONUS,
              amount: 800,
              balanceBefore: 0,
              balanceAfter: 800,
              referenceId: 'WELCOME-STREAK-SEED',
              description: 'Thưởng chuỗi kỷ luật khởi tạo tài khoản hội viên',
              createdAt: twoDaysAgo,
            },
            {
              walletId: memberWallet.id,
              type: WalletTransactionType.WORKOUT_REWARD,
              amount: 240,
              balanceBefore: 800,
              balanceAfter: 1040,
              referenceId: session1.id,
              description: 'Hoàn thành Buổi tập Toàn thân Cơ bản #1',
              createdAt: twoDaysAgo,
            },
            {
              walletId: memberWallet.id,
              type: WalletTransactionType.WORKOUT_REWARD,
              amount: 210,
              balanceBefore: 1040,
              balanceAfter: 1250,
              referenceId: session2.id,
              description: 'Hoàn thành Buổi tập Sức bền & Core #2',
              createdAt: oneDayAgo,
            },
          ],
        });
      }
    }
  }

  // 6. Eight Vouchers across 3 Categories (F&B, Nutrition & Retail, Sportswear)
  const vouchersSeed = [
    {
      code: 'v-phuclong',
      category: VoucherCategory.F_AND_B,
      partnerName: 'Phúc Long',
      title: 'Giảm 30.000đ trà/cà phê',
      description:
        'Áp dụng tại toàn hệ thống Phúc Long Coffee & Tea cho đơn từ 60.000đ.',
      discountLabel: 'Giảm 30.000đ',
      costFitPoints: 400,
      stock: 100,
      isActive: true,
      validUntil: expiresNextYear,
    },
    {
      code: 'v-jollibee',
      category: VoucherCategory.F_AND_B,
      partnerName: 'Jollibee',
      title: 'Combo Ức gà Healthy giảm 35.000đ',
      description:
        'Xuất trình mã QR tại quầy Jollibee để nhận ưu đãi phần ăn giàu đạm.',
      discountLabel: 'Giảm 35.000đ',
      costFitPoints: 450,
      stock: 80,
      isActive: true,
      validUntil: expiresNextYear,
    },
    {
      code: 'v-lotteria',
      category: VoucherCategory.F_AND_B,
      partnerName: 'Lotteria',
      title: 'Ưu đãi Salad & Nước khoáng giảm 25.000đ',
      description: 'Hạn sử dụng 14 ngày từ thời điểm đổi E-Voucher.',
      discountLabel: 'Giảm 25.000đ',
      costFitPoints: 300,
      stock: 90,
      isActive: true,
      validUntil: expiresNextYear,
    },
    {
      code: 'v-freshbowl',
      category: VoucherCategory.F_AND_B,
      partnerName: 'FreshBowl Healthy',
      title: 'Giảm 40.000đ Poke Bowl',
      description:
        'Áp dụng cho toàn bộ thực đơn Poke Bowl ức gà / cá hồi tươi.',
      discountLabel: 'Giảm 40.000đ',
      costFitPoints: 500,
      stock: 75,
      isActive: true,
      validUntil: expiresNextYear,
    },
    {
      code: 'v-wheystore',
      category: VoucherCategory.NUTRITION_MART,
      partnerName: 'WheyStore VN',
      title: 'Giảm 100.000đ Whey/BCAA',
      description:
        'Áp dụng tại cửa hàng và đặt hàng trực tuyến cho đơn Whey Isolate hoặc BCAA.',
      discountLabel: 'Giảm 100.000đ',
      costFitPoints: 800,
      stock: 50,
      isActive: true,
      validUntil: expiresNextYear,
    },
    {
      code: 'v-coopmart',
      category: VoucherCategory.NUTRITION_MART,
      partnerName: 'Co.opmart',
      title: 'Phiếu mua thực phẩm sạch 50.000đ',
      description:
        'Áp dụng tại quầy thịt, trứng, cá và rau củ tươi sống trên hệ thống Co.opmart.',
      discountLabel: 'Phiếu 50.000đ',
      costFitPoints: 600,
      stock: 60,
      isActive: true,
      validUntil: expiresNextYear,
    },
    {
      code: 'v-winmart',
      category: VoucherCategory.NUTRITION_MART,
      partnerName: 'WinMart',
      title: 'Giảm 30.000đ rau củ/ức gà',
      description:
        'Áp dụng tại WinMart / WinMart+ cho hóa đơn thực phẩm tươi sạch từ 100.000đ.',
      discountLabel: 'Giảm 30.000đ',
      costFitPoints: 400,
      stock: 70,
      isActive: true,
      validUntil: expiresNextYear,
    },
    {
      code: 'v-coolmate',
      category: VoucherCategory.APPAREL,
      partnerName: 'Coolmate Active',
      title: 'Giảm 80.000đ áo/quần tập Active',
      description:
        'Áp dụng cho dòng trang phục thể thao nhanh khô Coolmate Active.',
      discountLabel: 'Giảm 80.000đ',
      costFitPoints: 700,
      stock: 45,
      isActive: true,
      validUntil: expiresNextYear,
    },
  ];

  const voucherMap: Record<string, string> = {};
  for (const v of vouchersSeed) {
    const upsertedVoucher = await prisma.voucher.upsert({
      where: { code: v.code },
      update: resetDemoState
        ? v
        : {
            category: v.category,
            partnerName: v.partnerName,
            title: v.title,
            description: v.description,
            discountLabel: v.discountLabel,
            costFitPoints: v.costFitPoints,
            isActive: v.isActive,
          },
      create: v,
    });
    voucherMap[v.code] = upsertedVoucher.id;
  }

  // 7. Sample Partner Redemptions (for B2B Portal initial reconciliation view)
  const existingRedemptions = await prisma.voucherRedemption.count();
  if (existingRedemptions === 0) {
    await prisma.voucherRedemption.createMany({
      data: [
        {
          redemptionCode: 'FG-PL-8801A2',
          qrPayload: 'FITGO:VOUCHER:FG-PL-8801A2',
          userId: ngocId,
          voucherId: voucherMap['v-phuclong'],
          gymPartnerId: fitGymQ10.id,
          costFitPoints: 400,
          balanceBefore: 2880,
          balanceAfter: 2480,
          status: VoucherRedemptionStatus.USED,
          redeemedAt: twoDaysAgo,
          usedAt: oneDayAgo,
          expiresAt: expiresNextYear,
        },
        {
          redemptionCode: 'FG-JB-4429C1',
          qrPayload: 'FITGO:VOUCHER:FG-JB-4429C1',
          userId: createdPeers['nam.le@fitgo.vn'],
          voucherId: voucherMap['v-jollibee'],
          gymPartnerId: fitGymQ10.id,
          costFitPoints: 450,
          balanceBefore: 2270,
          balanceAfter: 1820,
          status: VoucherRedemptionStatus.ISSUED,
          redeemedAt: oneDayAgo,
          expiresAt: expiresNextYear,
        },
        {
          redemptionCode: 'FG-CM-7190F4',
          qrPayload: 'FITGO:VOUCHER:FG-CM-7190F4',
          userId: createdPeers['han.pham@fitgo.vn'],
          voucherId: voucherMap['v-coolmate'],
          gymPartnerId: fitGymQ10.id,
          costFitPoints: 700,
          balanceBefore: 1640,
          balanceAfter: 940,
          status: VoucherRedemptionStatus.ISSUED,
          redeemedAt: oneDayAgo,
          expiresAt: expiresNextYear,
        },
      ],
    });
  }

  return {
    gymsCount: await prisma.gymPartner.count(),
    usersCount: await prisma.user.count(),
    codesCount: await prisma.membershipCode.count(),
    exercisesCount: await prisma.exercise.count(),
    vouchersCount: await prisma.voucher.count(),
    demoAccounts: {
      memberEmail: 'member@fitgo.vn',
      partnerEmail: 'partner@fitgymq10.vn',
      activationCode: 'FITGOGYM26',
    },
  };
}
