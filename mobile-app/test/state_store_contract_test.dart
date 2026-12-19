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
      id: 'db-cuid-squat',
      exerciseCode: 'SQUAT',
      orderLabel: '01',
      name: 'Bodyweight Squat',
      groupCode: ExerciseGroupCode.leg,
      groupName: 'Tập chân',
      videoUrl: 'assets/videos/squat.mp4',
      isTodayFeatured: true,
      targetMuscles: 'Đùi trước · Cơ mông · Core',
      prescription: '3×12',
      targetReps: 12,
      pointsPerRep: 10,
      guideSummary: 'Đặt chân rộng bằng vai',
      safetyNote: 'Giữ lưng thẳng',
    );
    expect(apiSquat, equals(FitGoSeedData.exercises.first));
    expect(apiSquat.hashCode, equals(FitGoSeedData.exercises.first.hashCode));
  });

  test('Seed invariants match 12 exercises (4 groups), 8 foods, 8 vouchers, 7 goals, 7 comparison rows', () {
    expect(FitGoSeedData.initialPoints, 1250);
    expect(FitGoSeedData.dailyPointsCap, 500);
    expect(FitGoSeedData.freeAiTurnsDefault, 10);
    expect(FitGoSeedData.exercises.length, 12);
    expect(
      FitGoSeedData.exercises.where((e) => e.isTodayFeatured).length,
      3,
    );
    for (final group in ExerciseGroupCode.values) {
      expect(
        FitGoSeedData.exercises.where((e) => e.groupCode == group).length,
        3,
        reason: '${group.label} must contain 3 exercises',
      );
    }
    expect(FitGoSeedData.foods.length, 8);
    expect(FitGoSeedData.fitnessGoals.length, 7);
    expect(FitGoSeedData.supportedBanks.length, 4);
    expect(FitGoSeedData.planComparisonRows.length, 7);
    expect(FitGoSeedData.vouchers.length, 8);
  });

  test('Offline body profile calculation updates Mifflin-St Jeor targets accurately', () async {
    final store = createOfflineStore();
    expect(store.profile.hasBodyProfile, isFalse);

    final res = await store.saveProfileV2Remote(
      heightCm: 170,
      weightKg: 68,
      age: 22,
      gender: GenderOption.male,
      fitnessGoal: 'Giảm mỡ',
    );
    expect(res.success, isTrue);
    expect(store.profile.bmi, 23.5);
    expect(store.profile.targetKcal, 1893);
    expect(store.profile.targetProteinG, 122);
    expect(store.profile.hasBodyProfile, isTrue);
  });

  test('Offline voucher preview calculates Before -> After without deducting', () async {
    final store = createOfflineStore();
    final phucLong = FitGoSeedData.vouchers.first; // 400 FitPoints

    final preview = await store.previewVoucherRemote(phucLong);
    expect(preview.success, isTrue);
    expect(preview.data?.canRedeem, isTrue);
    expect(preview.data?.balanceBefore, 1250);
    expect(preview.data?.balanceAfter, 850);
    expect(store.fitPoints, 1250);
  });
}
