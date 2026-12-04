import 'package:fitgo_mobile/ai/workout_session_tracker.dart';
import 'package:fitgo_mobile/data/seed_data.dart';
import 'package:fitgo_mobile/models/fitgo_models.dart';
import 'package:fitgo_mobile/services/api_client.dart';
import 'package:fitgo_mobile/services/fitgo_state_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  FitGoStateStore createOfflineStore() {
    return FitGoStateStore(
      apiClient: FitGoApiClient(baseUrl: 'http://127.0.0.1:49999/api/v1'),
    );
  }

  test('VoucherCategoryLabel maps all 3 catalog groups between UI and API', () {
    expect(VoucherCategory.fnb.apiValue, 'F_AND_B');
    expect(VoucherCategory.nutritionRetail.apiValue, 'NUTRITION_MART');
    expect(VoucherCategory.sportswear.apiValue, 'APPAREL');

    expect(VoucherCategoryLabel.fromApi('F_AND_B'), VoucherCategory.fnb);
    expect(
      VoucherCategoryLabel.fromApi('NUTRITION_MART'),
      VoucherCategory.nutritionRetail,
    );
    expect(VoucherCategoryLabel.fromApi('APPAREL'), VoucherCategory.sportswear);
    expect(VoucherCategoryLabel.fromApi('UNKNOWN'), VoucherCategory.fnb);
  });

  test('ExerciseItem equality compares by exerciseCode across seed vs API copies', () {
    const apiSquat = ExerciseItem(
      id: 'db-uuid-squat',
      exerciseCode: 'SQUAT',
      orderLabel: '01',
      name: 'Bodyweight Squat',
      targetMuscles: 'Đùi trước & Mông',
      prescription: '3 hiệp × 12 lần',
      targetReps: 12,
      pointsPerRep: 10,
      guideSummary: 'Đặt máy ngang hông',
      safetyNote: 'Giữ lưng thẳng',
    );
    expect(apiSquat, equals(FitGoSeedData.exercises.first));
    expect(apiSquat.hashCode, equals(FitGoSeedData.exercises.first.hashCode));
  });

  test('Seed invariants match 8 vouchers, 3 B2C plans, 500 daily cap', () {
    expect(FitGoSeedData.initialPoints, 1250);
    expect(FitGoSeedData.dailyPointsCap, 500);
    expect(FitGoSeedData.vouchers.length, 8);
    expect(
      FitGoSeedData.vouchers.map((v) => v.category).toSet(),
      equals({
        VoucherCategory.fnb,
        VoucherCategory.nutritionRetail,
        VoucherCategory.sportswear,
      }),
    );
    expect(FitGoSeedData.b2cPlans.map((p) => p.amountVnd), [79000, 199000, 599000]);
  });

  test('Offline B2B2C activation validates code and unlocks x2 multiplier', () async {
    final store = createOfflineStore();
    expect(store.membership.isPremium, isFalse);

    final invalidRes = await store.activateGymCodeRemote('INVALID-999');
    expect(invalidRes.success, isFalse);
    expect(store.membership.isPremium, isFalse);

    final validRes = await store.activateGymCodeRemote('fitgogym26');
    expect(validRes.success, isTrue);
    expect(store.membership.tier, MembershipTier.b2b2cGym);
    expect(store.membership.isPremium, isTrue);
    expect(store.membership.activatedCode, 'FITGOGYM26');
  });

  test('Offline B2C upgrade and profile completion update plan & membership state', () async {
    final store = createOfflineStore();
    expect(store.isSamplePlan, isTrue);

    final b2cRes = await store.checkoutB2cRemote(
      FitGoSeedData.b2cPlans[1],
      'MOMO',
    );
    expect(b2cRes.success, isTrue);
    expect(b2cRes.data?.paymentProvider, 'MOMO');
    expect(store.membership.tier, MembershipTier.b2cPersonal);

    store.updateProfile(
      goal: 'Tăng sức bền Tim mạch',
      experienceLevel: 'Trung cấp (3–12 tháng)',
      sessionsPerWeek: 4,
    );
    expect(store.isSamplePlan, isFalse);
    expect(store.profile.profileCompleted, isTrue);
  });

  test('Offline voucher preview, redemption, and insufficient-points guard', () async {
    final store = createOfflineStore();
    final cheapVoucher = FitGoSeedData.vouchers.first; // 300 FitPoints
    final midVoucher = FitGoSeedData.vouchers[6]; // Coolmate 800 FitPoints

    final preview = await store.previewVoucherRemote(cheapVoucher);
    expect(preview.success, isTrue);
    expect(preview.data?.canRedeem, isTrue);
    expect(preview.data?.balanceBefore, 1250);
    expect(preview.data?.balanceAfter, 950);

    final redeem1 = await store.redeemVoucherRemote(cheapVoucher);
    expect(redeem1.success, isTrue);
    expect(store.fitPoints, 950);
    expect(store.redeemedVouchers.first.redemptionCode, startsWith('FG-'));

    // Spend another 800 -> remaining 150
    final redeem2 = await store.redeemVoucherRemote(midVoucher);
    expect(redeem2.success, isTrue);
    expect(store.fitPoints, 150);

    // Try spending 300 when only 150 left -> blocked
    final blocked = await store.redeemVoucherRemote(cheapVoucher);
    expect(blocked.success, isFalse);
    expect(store.fitPoints, 150);
  });

  test('Offline workout completion enforces 500 daily cap with x2 premium multiplier', () async {
    final store = createOfflineStore();
    await store.activateGymCodeRemote('FITGOGYM26'); // x2 multiplier

    // SQUAT = 10 pts/rep * 2 = 20 pts/rep. 30 reps = 600 raw -> capped at 500!
    final result = await store.completeWorkoutSession(
      const WorkoutSessionPayload(
        title: 'AI Pose Workout - SQUAT',
        durationSec: 90,
        isSamplePlan: true,
        exerciseCode: 'SQUAT',
        repCount: 30,
        accuracyScore: 94.0,
        postureErrors: <String>[],
        avgInferenceMs: 9,
        clientPlatform: 'FLUTTER_WEB',
      ),
    );

    expect(result.multiplier, 2);
    expect(result.rawPoints, 600);
    expect(result.pointsAwarded, 500);
    expect(result.capped, isTrue);
    expect(result.dailyEarned, 500);
    expect(result.remainingDailyCap, 0);
    expect(store.fitPoints, 1750);
  });
}
