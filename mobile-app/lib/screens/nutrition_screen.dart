import 'package:material_ui/material_ui.dart';
import '../data/seed_data.dart';
import '../models/fitgo_models.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';
import '../widgets/wireframe_primitives.dart';

class NutritionScreen extends StatefulWidget {
  const NutritionScreen({
    super.key,
    required this.store,
    required this.onOpenUpgrade,
  });

  final FitGoStateStore store;
  final VoidCallback onOpenUpgrade;

  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> {
  final _heightCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _gramsCtrl = TextEditingController(text: '200');

  GenderOption _gender = GenderOption.male;
  String _goal = FitGoSeedData.fitnessGoals.first;
  String? _selectedFoodId;
  bool _syncedFromStore = false;

  @override
  void initState() {
    super.initState();
    _syncControllersFromStore();
  }

  void _syncControllersFromStore() {
    final p = widget.store.profile;
    if (p.heightCm != null) _heightCtrl.text = p.heightCm.toString();
    if (p.weightKg != null) {
      final w = p.weightKg!;
      _weightCtrl.text = w == w.roundToDouble() ? w.toInt().toString() : w.toString();
    }
    if (p.age != null) _ageCtrl.text = p.age.toString();
    if (p.gender != null) _gender = p.gender!;
    if (FitGoSeedData.fitnessGoals.contains(p.goal)) {
      _goal = p.goal;
    }
    if (widget.store.foodCatalog.isNotEmpty) {
      final hasSelected = widget.store.foodCatalog.any(
        (f) => f.id == _selectedFoodId,
      );
      if (!hasSelected) {
        _selectedFoodId = widget.store.foodCatalog.first.id;
      }
    }
    _syncedFromStore = true;
  }

  @override
  void dispose() {
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _ageCtrl.dispose();
    _gramsCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSaveBodyProfile() async {
    final wf = WireframeStyle(widget.store.isWireframeMode);
    final h = int.tryParse(_heightCtrl.text.trim());
    final w = double.tryParse(_weightCtrl.text.trim().replaceAll(',', '.'));
    final a = int.tryParse(_ageCtrl.text.trim());

    if (h == null || h < 100 || h > 250) {
      ScaffoldMessenger.of(context).showSnackBar(
        wf.snackBar(
          'Vui lòng nhập chiều cao hợp lệ (100 – 250 cm).',
          highFiBg: FitGoColors.orangeFit,
        ),
      );
      return;
    }
    if (w == null || w < 30 || w > 250) {
      ScaffoldMessenger.of(context).showSnackBar(
        wf.snackBar(
          'Vui lòng nhập cân nặng hợp lệ (30 – 250 kg).',
          highFiBg: FitGoColors.orangeFit,
        ),
      );
      return;
    }
    if (a == null || a < 13 || a > 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        wf.snackBar(
          'Vui lòng nhập tuổi hợp lệ (13 – 100 tuổi).',
          highFiBg: FitGoColors.orangeFit,
        ),
      );
      return;
    }

    final res = await widget.store.saveProfileV2Remote(
      heightCm: h,
      weightKg: w,
      age: a,
      gender: _gender,
      fitnessGoal: _goal,
    );
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      wf.snackBar(
        res.success
            ? 'Đã lưu hồ sơ cơ thể và cập nhật mục tiêu calo cá nhân.'
            : (res.errorMessage ?? 'Không thể lưu hồ sơ cơ thể.'),
        highFiBg:
            res.success ? FitGoColors.emeraldFit : FitGoColors.orangeFit,
      ),
    );
  }

  Future<void> _handleAddMeal() async {
    final wf = WireframeStyle(widget.store.isWireframeMode);
    final foodId = _selectedFoodId ??
        (widget.store.foodCatalog.isNotEmpty
            ? widget.store.foodCatalog.first.id
            : null);
    final grams = int.tryParse(_gramsCtrl.text.trim());

    if (foodId == null || foodId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        wf.snackBar(
          'Danh mục thực phẩm đang tải, vui lòng thử lại.',
          highFiBg: FitGoColors.orangeFit,
        ),
      );
      return;
    }
    if (grams == null || grams <= 0 || grams > 5000) {
      ScaffoldMessenger.of(context).showSnackBar(
        wf.snackBar(
          'Vui lòng nhập khối lượng hợp lệ (1 – 5000 gr).',
          highFiBg: FitGoColors.orangeFit,
        ),
      );
      return;
    }

    final res = await widget.store.logNutritionMealRemote(
      foodItemId: foodId,
      grams: grams,
    );
    if (!mounted) return;
    if (!res.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        wf.snackBar(
          res.errorMessage ?? 'Không thể ghi nhận thực phẩm.',
          highFiBg: FitGoColors.orangeFit,
        ),
      );
    }
  }

  Future<void> _handleDeleteMeal(String mealId) async {
    final wf = WireframeStyle(widget.store.isWireframeMode);
    final res = await widget.store.deleteNutritionMealRemote(mealId);
    if (!mounted) return;
    if (!res.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        wf.snackBar(
          res.errorMessage ?? 'Không thể xóa món ăn.',
          highFiBg: FitGoColors.orangeFit,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final isWf = store.isWireframeMode;
    final wf = WireframeStyle(isWf);

    if (!store.isPremium) {
      return Padding(
        padding: const EdgeInsets.all(18),
        child: Center(
          child: WireframeDashedBox(
            enabled: isWf,
            borderRadius: 20,
            backgroundColor: Colors.white,
            strokeWidth: 1.5,
            padding: const EdgeInsets.all(22),
            highFiDecoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: FitGoColors.slateBorder),
              boxShadow: FitGoColors.cardShadow,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: wf.softSurface(FitGoColors.orangeSoft),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: 28,
                    color: wf.ink(FitGoColors.orangeFit),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Dinh dưỡng là tính năng Premium',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: wf.headingFont,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: wf.ink(FitGoColors.navyFit),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Mở khóa tính chỉ số BMI & mục tiêu calo cá nhân (Mifflin-St Jeor), nhập thực phẩm món Việt tính calo hằng ngày và nhận cảnh báo vượt ngưỡng.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: wf.muted(FitGoColors.slateMuted),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: widget.onOpenUpgrade,
                    style: wf.primaryButtonStyle(
                      highFiBg: FitGoColors.orangeFit,
                    ),
                    child: const Text('Xem gói Premium'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (!_syncedFromStore ||
        (_selectedFoodId == null && store.foodCatalog.isNotEmpty) ||
        (_selectedFoodId != null &&
            !store.foodCatalog.any((f) => f.id == _selectedFoodId) &&
            store.foodCatalog.isNotEmpty)) {
      _selectedFoodId = store.foodCatalog.first.id;
    }

    final summary = store.nutritionToday;
    final bmi = store.profile.bmi ?? summary.bmi;
    final targetKcal = store.profile.targetKcal ?? summary.targetKcal;
    final targetProtein = store.profile.targetProteinG ?? summary.targetProteinG;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dinh dưỡng cá nhân hóa',
            style: TextStyle(
              fontFamily: wf.headingFont,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: wf.ink(FitGoColors.navyFit),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Tính mục tiêu theo công thức Mifflin-St Jeor & theo dõi calo món Việt',
            style: TextStyle(
              fontSize: 12,
              color: wf.muted(FitGoColors.slateMuted),
            ),
          ),
          const SizedBox(height: 12),

          // Card 1: Body Profile (Hồ sơ cơ thể)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: wf.border(FitGoColors.slateBorder)),
              boxShadow: isWf ? null : FitGoColors.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hồ sơ cơ thể',
                  style: TextStyle(
                    fontFamily: wf.headingFont,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: wf.ink(FitGoColors.navyFit),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _UnitInputField(
                        controller: _heightCtrl,
                        hint: '170',
                        suffix: 'cm',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _UnitInputField(
                        controller: _weightCtrl,
                        hint: '68',
                        suffix: 'kg',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _UnitInputField(
                        controller: _ageCtrl,
                        hint: '22',
                        suffix: 'tuổi',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: _CleanDropdown<GenderOption>(
                        value: _gender,
                        items: GenderOption.values
                            .map(
                              (g) => DropdownMenuItem(
                                value: g,
                                child: Text(g.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _gender = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 6,
                      child: _CleanDropdown<String>(
                        value: _goal,
                        items: FitGoSeedData.fitnessGoals
                            .map(
                              (g) => DropdownMenuItem(
                                value: g,
                                child: Text(g),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _goal = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 40,
                  child: ElevatedButton(
                    onPressed:
                        store.isSavingProfile ? null : _handleSaveBodyProfile,
                    style: wf.primaryButtonStyle(
                      highFiBg: FitGoColors.emeraldFit,
                    ),
                    child: Text(
                      store.isSavingProfile
                          ? 'Đang tính toán…'
                          : 'Tính mục tiêu cá nhân',
                    ),
                  ),
                ),
                if (bmi != null && targetKcal != null) ...[
                  const SizedBox(height: 10),
                  WireframeDashedBox(
                    enabled: isWf,
                    borderRadius: 12,
                    backgroundColor: WireframeColors.surface,
                    strokeWidth: 1.4,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    highFiDecoration: BoxDecoration(
                      color: FitGoColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: FitGoColors.emeraldFit.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.monitor_weight_outlined,
                          size: 16,
                          color: wf.ink(FitGoColors.emeraldDark),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'BMI ${bmi.toStringAsFixed(1)} · Mục tiêu ${formatPoints(targetKcal)} kcal/ngày · Đạm ~${targetProtein ?? 0}g',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: wf.ink(FitGoColors.navyFit),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Card 2: Food Logger (Nhập thực phẩm)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: wf.border(FitGoColors.slateBorder)),
              boxShadow: isWf ? null : FitGoColors.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nhập thực phẩm hôm nay',
                  style: TextStyle(
                    fontFamily: wf.headingFont,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: wf.ink(FitGoColors.navyFit),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: _CleanDropdown<String>(
                        value: _selectedFoodId,
                        items: store.foodCatalog
                            .map(
                              (f) => DropdownMenuItem(
                                value: f.id,
                                child: Text(
                                  '${f.name} (${f.kcalPer100g} kcal/100g)',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _selectedFoodId = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 3,
                      child: _UnitInputField(
                        controller: _gramsCtrl,
                        hint: '200',
                        suffix: 'gr',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 40,
                  child: ElevatedButton.icon(
                    onPressed: store.isLoggingMeal ? null : _handleAddMeal,
                    style: wf.primaryButtonStyle(
                      highFiBg: FitGoColors.emeraldFit,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 17),
                    label: Text(
                      store.isLoggingMeal
                          ? 'Đang lưu…'
                          : 'Thêm và tính calo',
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                if (summary.meals.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: FitGoColors.slateBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: wf.border(FitGoColors.slateBorder),
                      ),
                    ),
                    child: Text(
                      'Chưa có thực phẩm nào được ghi nhận hôm nay.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: wf.muted(FitGoColors.slateMuted),
                      ),
                    ),
                  )
                else
                  Column(
                    children: [
                      for (final meal in summary.meals) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: FitGoColors.slateBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: wf.border(FitGoColors.slateBorder),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${meal.foodNameSnapshot} (${meal.grams}g)',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: wf.ink(FitGoColors.navyFit),
                                      ),
                                    ),
                                    Text(
                                      '${meal.kcal} kcal · Đạm ${meal.proteinG}g',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: wf.muted(FitGoColors.slateMuted),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Xóa món ăn',
                                onPressed: store.isLoggingMeal
                                    ? null
                                    : () => _handleDeleteMeal(meal.id),
                                icon: Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: wf.ink(const Color(0xFFDC2626)),
                                ),
                                style: IconButton.styleFrom(
                                  minimumSize: const Size(28, 28),
                                  padding: EdgeInsets.zero,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),

                const SizedBox(height: 8),
                Divider(color: wf.border(FitGoColors.slateBorder)),
                const SizedBox(height: 6),

                // Daily Total Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Tổng hôm nay',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: wf.ink(FitGoColors.navyFit),
                      ),
                    ),
                    Text(
                      '${formatPoints(summary.totalKcal)} kcal · Đạm ${summary.totalProteinG}g',
                      style: TextStyle(
                        fontFamily: wf.headingFont,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: summary.isOverTarget
                            ? wf.ink(const Color(0xFFDC2626))
                            : wf.ink(FitGoColors.emeraldDark),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),

                if (summary.isOverTarget) ...[
                  const SizedBox(height: 8),
                  WireframeDashedBox(
                    enabled: isWf,
                    borderRadius: 12,
                    backgroundColor: WireframeColors.surface,
                    strokeWidth: 1.5,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 8,
                    ),
                    highFiDecoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFEF4444)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 17,
                          color: wf.ink(const Color(0xFFB91C1C)),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            '⚠ Đã vượt mức calo đề xuất ${formatPoints(summary.overByKcal)} kcal!',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: wf.ink(const Color(0xFFB91C1C)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UnitInputField extends StatelessWidget {
  const _UnitInputField({
    required this.controller,
    required this.hint,
    required this.suffix,
  });

  final TextEditingController controller;
  final String hint;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          hintText: hint,
          suffixText: suffix,
          suffixStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: FitGoColors.slateMuted,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 9,
          ),
        ),
      ),
    );
  }
}

class _CleanDropdown<T> extends StatelessWidget {
  const _CleanDropdown({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FitGoColors.slateInputBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: FitGoColors.slateText,
          ),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
