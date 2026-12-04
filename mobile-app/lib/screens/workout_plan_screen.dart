import 'package:material_ui/material_ui.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';
import '../widgets/wireframe_primitives.dart';

class WorkoutPlanScreen extends StatelessWidget {
  const WorkoutPlanScreen({
    super.key,
    required this.store,
    required this.onStartAiPose,
    required this.onOpenRewards,
  });

  final FitGoStateStore store;
  final VoidCallback onStartAiPose;
  final VoidCallback onOpenRewards;

  void _openQuickProfileSheet(BuildContext context) {
    String goal = store.profile.goal;
    String level = store.profile.experienceLevel;
    int sessions = store.profile.sessionsPerWeek;

    final goalOptions = <String>{
      'Giảm mỡ & Tăng cơ bền vững',
      'Tăng sức bền Tim mạch',
      'Làm quen máy tập cho Tân thủ',
      goal,
    }.toList();

    final levelOptions = <String>{
      'Người mới tập (0–3 tháng)',
      'Trung cấp (3–12 tháng)',
      'Nâng cao (12+ tháng)',
      level,
    }.toList();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => ListenableBuilder(
          listenable: store,
          builder: (ctx, _) {
            final saving = store.isSavingProfile;
            final wf = WireframeStyle(store.isWireframeMode);
            return Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                18,
                18,
                18 + MediaQuery.viewInsetsOf(ctx).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Thiết lập Hồ sơ Tập luyện',
                    style: TextStyle(
                      fontFamily: wf.headingFont,
                      fontFamilyFallback: wf.fallback,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: wf.ink(FitGoColors.navyFit),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Giúp FitGo điều chỉnh lộ trình theo khuyến nghị ACSM. Bạn có thể bỏ qua để xem lịch mẫu ngay.',
                    style: TextStyle(
                      fontSize: 12,
                      color: wf.muted(FitGoColors.slateMuted),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Mục tiêu chính',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: goalOptions
                        .map(
                          (item) => ChoiceChip(
                            label: Text(item, style: const TextStyle(fontSize: 11)),
                            selected: goal == item,
                            onSelected: saving
                                ? null
                                : (_) => setModalState(() => goal = item),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Kinh nghiệm tập gym',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: levelOptions
                        .map(
                          (item) => ChoiceChip(
                            label: Text(item, style: const TextStyle(fontSize: 11)),
                            selected: level == item,
                            onSelected: saving
                                ? null
                                : (_) => setModalState(() => level = item),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Số buổi / tuần',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                      ),
                      DropdownButton<int>(
                        value: sessions.clamp(2, 5),
                        items: const [
                          DropdownMenuItem(value: 2, child: Text('2 buổi/tuần')),
                          DropdownMenuItem(value: 3, child: Text('3 buổi/tuần')),
                          DropdownMenuItem(value: 4, child: Text('4 buổi/tuần')),
                          DropdownMenuItem(value: 5, child: Text('5 buổi/tuần')),
                        ],
                        onChanged: saving
                            ? null
                            : (val) {
                                if (val != null) {
                                  setModalState(() => sessions = val);
                                }
                              },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: saving ? null : () => Navigator.of(ctx).pop(),
                          child: const Text('Thiết lập sau'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: saving
                              ? null
                              : () async {
                                  final res = await store.updateProfileRemote(
                                    goal: goal,
                                    experienceLevel: level,
                                    sessionsPerWeek: sessions,
                                  );
                                  if (!ctx.mounted) return;
                                  Navigator.of(ctx).pop();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    wf.snackBar(
                                      res.success
                                          ? 'Đã lưu hồ sơ & chuyển sang Lộ trình cá nhân hóa!'
                                          : (res.errorMessage ??
                                              'Không thể lưu hồ sơ.'),
                                      highFiBg: res.success
                                          ? FitGoColors.emeraldFit
                                          : FitGoColors.orangeFit,
                                    ),
                                  );
                                },
                          style: wf.primaryButtonStyle(
                            highFiBg: FitGoColors.emeraldFit,
                          ),
                          child: Text(saving ? 'Đang lưu…' : 'Lưu lộ trình'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dailyProgress = store.dailyCap > 0
        ? (store.dailyEarnedPoints / store.dailyCap).clamp(0.0, 1.0)
        : 0.0;
    const days = ['T2 ✓', 'T3 ✓', 'T4 ✓', 'T5 ✓', 'T6 ✓', 'T7 ✓', 'CN'];
    final wf = WireframeStyle(store.isWireframeMode);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Top Header + FitPoints Pill
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Chào buổi tập, ${store.profile.fullName} 👋',
                    style: TextStyle(
                      fontSize: 12,
                      color: wf.muted(FitGoColors.slateMuted),
                    ),
                  ),
                  Text(
                    'Hôm nay tập gì nào?',
                    style: TextStyle(
                      fontFamily: wf.headingFont,
                      fontFamilyFallback: wf.fallback,
                      fontWeight: FontWeight.w800,
                      fontSize: 17.5,
                      color: wf.ink(FitGoColors.navyFit),
                    ),
                  ),
                ],
              ),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onOpenRewards,
              child: WireframeDashedBox(
                enabled: wf.enabled,
                borderRadius: 20,
                strokeWidth: 1.3,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                highFiDecoration: BoxDecoration(
                  color: FitGoColors.orangeSoft,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: FitGoColors.orangeFit.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.stars_rounded,
                      size: 16,
                      color: wf.accent(FitGoColors.orangeFit),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      formatPoints(store.fitPoints),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: wf.ink(FitGoColors.orangeFit),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Sample vs Personalized Plan Badge + Quick Profile Trigger
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: wf.cardDecoration(),
          child: Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    WireframeDashedBox(
                      enabled: wf.enabled,
                      borderRadius: 8,
                      strokeWidth: 1.2,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      highFiDecoration: BoxDecoration(
                        color: store.isSamplePlan
                            ? FitGoColors.emeraldSoft
                            : FitGoColors.orangeSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        store.isSamplePlan
                            ? 'Lịch mẫu tân thủ'
                            : 'Lịch cá nhân hóa',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: wf.ink(
                            store.isSamplePlan
                                ? FitGoColors.emeraldDark
                                : FitGoColors.orangeFit,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      '${store.profile.sessionsPerWeek} buổi/tuần • ${store.profile.goal}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: wf.ink(FitGoColors.slateText),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              TextButton(
                onPressed: () => _openQuickProfileSheet(context),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 28),
                ),
                child: Text(
                  store.isSamplePlan ? 'Hồ sơ nhanh' : 'Chỉnh hồ sơ',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: wf.ink(FitGoColors.orangeFit),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Daily Streak & Daily Cap Card
        WireframeDashedBox(
          enabled: wf.enabled,
          borderRadius: 24,
          strokeWidth: 1.8,
          padding: const EdgeInsets.all(16),
          highFiDecoration: BoxDecoration(
            color: FitGoColors.navyFit,
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x220F172A),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: wf.enabled
                                ? Colors.white
                                : FitGoColors.orangeFit.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: wf.enabled
                                  ? WireframeColors.dashedBorder
                                  : FitGoColors.orangeFit
                                      .withValues(alpha: 0.4),
                            ),
                          ),
                          child: Icon(
                            Icons.local_fire_department,
                            color: wf.accent(FitGoColors.orangeFit),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${store.streakDays} Ngày Kỷ Luật',
                                style: TextStyle(
                                  fontFamily: wf.headingFont,
                                  fontFamilyFallback: wf.fallback,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: wf.ink(Colors.white),
                                ),
                              ),
                              Text(
                                'Tập đều với AI Pose để tích FitPoints mỗi ngày',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: wf.muted(const Color(0xFFCBD5E1)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color:
                          wf.enabled ? Colors.white : const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: wf.enabled
                            ? WireframeColors.dashedBorder
                            : FitGoColors.emeraldFit.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      store.membership.isPremium ? '★ PREMIUM' : 'FREEMIUM',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: wf.ink(FitGoColors.emeraldFit),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: List.generate(days.length, (i) {
                  final isToday = i == 6;
                  final todayDone = isToday && store.dailyEarnedPoints > 0;
                  final highFiBg = isToday && !todayDone
                      ? const Color(0xFF1E293B)
                      : FitGoColors.emeraldFit;
                  final wfBg = isToday && !todayDone
                      ? Colors.white
                      : const Color(0xFFE2E8F0);
                  return Expanded(
                    child: Container(
                      margin: EdgeInsets.only(right: i == 6 ? 0 : 4),
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: wf.enabled ? wfBg : highFiBg,
                        borderRadius: BorderRadius.circular(8),
                        border: wf.enabled
                            ? Border.all(color: WireframeColors.dashedBorder)
                            : (isToday && !todayDone
                                ? Border.all(color: FitGoColors.orangeFit)
                                : null),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        todayDone ? 'CN ✓' : days[i],
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: wf.enabled
                              ? WireframeColors.ink
                              : (isToday && !todayDone
                                  ? FitGoColors.orangeFit
                                  : Colors.white),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Điểm tập luyện hôm nay (Daily Cap)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: wf.muted(const Color(0xFFCBD5E1)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${store.dailyEarnedPoints} / ${store.dailyCap} FitPoints',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: wf.ink(FitGoColors.emeraldFit),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: dailyProgress,
                  minHeight: 7,
                  backgroundColor: wf.enabled
                      ? const Color(0xFFCBD5E1)
                      : const Color(0xFF1E293B),
                  color: wf.enabled
                      ? WireframeColors.shellBorder
                      : FitGoColors.emeraldFit,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Prominent CTA "Tập AI ngay"
        WireframeDashedBox(
          enabled: wf.enabled,
          borderRadius: 18,
          strokeWidth: 1.8,
          padding: const EdgeInsets.all(14),
          highFiDecoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [FitGoColors.emeraldFit, Color(0xFF0D9488)],
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: FitGoColors.emeraldFit.withValues(alpha: 0.25),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: wf.enabled
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                        border: wf.enabled
                            ? Border.all(color: WireframeColors.dashedBorder)
                            : null,
                      ),
                      child: Text(
                        store.isSamplePlan
                            ? 'AI COACH • LỊCH MẪU TÂN THỦ'
                            : 'AI COACH • LỘ TRÌNH CÁ NHÂN HÓA',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: wf.ink(Colors.white),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      store.todayPlanTitle,
                      style: TextStyle(
                        fontFamily: wf.headingFont,
                        fontFamilyFallback: wf.fallback,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: wf.ink(Colors.white),
                      ),
                    ),
                    Text(
                      '${store.exercises.length} bài tập • Hỗ trợ đếm Rep AI Pose',
                      style: TextStyle(
                        fontSize: 11,
                        color: wf.muted(Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              WireframeDashedBox(
                enabled: wf.enabled,
                borderRadius: 12,
                backgroundColor: Colors.white,
                strokeWidth: 1.5,
                child: SizedBox(
                  height: 40,
                  child: ElevatedButton.icon(
                    onPressed: onStartAiPose,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: wf.enabled
                          ? Colors.transparent
                          : FitGoColors.orangeFit,
                      foregroundColor:
                          wf.enabled ? WireframeColors.ink : Colors.white,
                      elevation: 0,
                      shadowColor: Colors.transparent,
                      side: BorderSide.none,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.camera_alt_outlined, size: 16),
                    label: const Text(
                      'Tập AI ngay',
                      style: TextStyle(fontSize: 11.5),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        Text(
          'Danh sách bài tập hôm nay (Hỗ trợ AI)',
          style: TextStyle(
            fontFamily: wf.headingFont,
            fontFamilyFallback: wf.fallback,
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: wf.ink(FitGoColors.navyFit),
          ),
        ),
        const SizedBox(height: 8),

        ...store.exercises.map(
          (ex) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                store.selectExercise(ex);
                onStartAiPose();
              },
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: wf.cardDecoration(
                  highFiShadow: const [
                    BoxShadow(
                      color: Color(0x080F172A),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    WireframeDashedBox(
                      enabled: wf.enabled,
                      borderRadius: 12,
                      strokeWidth: 1.3,
                      highFiDecoration: BoxDecoration(
                        color: FitGoColors.emeraldSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: Center(
                          child: Text(
                            ex.orderLabel,
                            style: TextStyle(
                              fontFamily: wf.headingFont,
                              fontFamilyFallback: wf.fallback,
                              fontWeight: FontWeight.w800,
                              color: wf.ink(FitGoColors.emeraldDark),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  ex.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: wf.ink(FitGoColors.navyFit),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              WireframeDashedBox(
                                enabled: wf.enabled,
                                borderRadius: 6,
                                strokeWidth: 1.1,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                highFiDecoration: BoxDecoration(
                                  color: FitGoColors.emeraldSoft,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'AI Pose',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: wf.ink(FitGoColors.emeraldDark),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${ex.prescription} • ${ex.targetMuscles}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: wf.muted(FitGoColors.slateMuted),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: wf.softSurface(FitGoColors.orangeSoft),
                        shape: BoxShape.circle,
                        border: wf.enabled
                            ? Border.all(color: WireframeColors.dashedBorder)
                            : null,
                      ),
                      child: Icon(
                        Icons.play_arrow_rounded,
                        size: 20,
                        color: wf.accent(FitGoColors.orangeFit),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
