import 'package:material_ui/material_ui.dart';
import '../models/fitgo_models.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';
import '../widgets/wireframe_primitives.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.onStartExercise,
    required this.onOpenUpgrade,
    required this.onOpenNutrition,
    required this.onOpenRewards,
  });

  final FitGoStateStore store;
  final ValueChanged<ExerciseItem> onStartExercise;
  final VoidCallback onOpenUpgrade;
  final VoidCallback onOpenNutrition;
  final VoidCallback onOpenRewards;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ExerciseGroupCode? _expandedGroup;

  String _firstName(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? 'bạn' : parts.last;
  }

  IconData _groupIcon(ExerciseGroupCode group) {
    switch (group) {
      case ExerciseGroupCode.leg:
        return Icons.directions_run_rounded;
      case ExerciseGroupCode.chest:
        return Icons.fitness_center_rounded;
      case ExerciseGroupCode.shoulder:
        return Icons.accessibility_new_rounded;
      case ExerciseGroupCode.core:
        return Icons.bolt_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final isWf = store.isWireframeMode;
    final wf = WireframeStyle(isWf);
    final firstName = _firstName(store.profile.fullName);
    final todayFeatured = store.todayFeaturedExercises;

    const weekDays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    final activeDayCount = store.streakDays.clamp(0, 7);
    final capRatio = store.dailyCap > 0
        ? (store.dailyEarnedPoints / store.dailyCap).clamp(0.0, 1.0)
        : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Greeting Header + FitPoints Pill
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Chào $firstName 👋',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: wf.headingFont,
                        fontFamilyFallback: wf.fallback,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: wf.ink(FitGoColors.navyFit),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Hôm nay tập gì nào?',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: wf.muted(FitGoColors.slateMuted),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: widget.onOpenRewards,
                child: WireframeDashedBox(
                  enabled: isWf,
                  borderRadius: 999,
                  backgroundColor: Colors.white,
                  strokeWidth: 1.4,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  highFiDecoration: BoxDecoration(
                    color: FitGoColors.orangeSoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: FitGoColors.orangeFit.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 15,
                        color: wf.ink(FitGoColors.orangeFit),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${formatPoints(store.fitPoints)} FitPoints',
                        style: TextStyle(
                          fontFamily: wf.headingFont,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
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

          // 2. Expiring Soon Warning Banner (auto-shown when Premium <= 3 days remaining)
          if (store.isPremium && store.profile.isExpiringSoon) ...[
            WireframeDashedBox(
              enabled: isWf,
              borderRadius: 14,
              backgroundColor: WireframeColors.surface,
              strokeWidth: 1.5,
              padding: const EdgeInsets.all(12),
              highFiDecoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF59E0B)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.notifications_active_outlined,
                    size: 18,
                    color: wf.ink(const Color(0xFFB45309)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Gói Premium còn ${store.profile.daysRemaining ?? 0} ngày (hết hạn ${FitGoStateStore.formatDateShort(store.profile.membershipExpiresAtIso)}). ${store.profile.autoRenew ? 'Tự động gia hạn đang bật.' : 'Bạn đã tắt tự động gia hạn.'}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                        color: wf.ink(const Color(0xFF92400E)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // 3. Plan & Personalized Routine Status Card
          if (!store.isPremium)
            WireframeDashedBox(
              enabled: isWf,
              borderRadius: 16,
              backgroundColor: Colors.white,
              strokeWidth: 1.5,
              padding: const EdgeInsets.all(13),
              highFiDecoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: FitGoColors.slateBorder),
                boxShadow: FitGoColors.cardShadow,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: wf.softSurface(FitGoColors.slateBg),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: wf.border(FitGoColors.slateBorder),
                                ),
                              ),
                              child: Text(
                                'Gói Free',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: wf.ink(FitGoColors.slateText),
                                ),
                              ),
                            ),
                            Text(
                              'Còn ${store.aiTurnsRemaining}/10 lượt AI',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: wf.ink(FitGoColors.orangeFit),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Lộ trình chung · Chưa mở khóa dinh dưỡng cá nhân hóa',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: wf.muted(FitGoColors.slateMuted),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 36,
                    child: ElevatedButton(
                      onPressed: widget.onOpenUpgrade,
                      style: wf.primaryButtonStyle(
                        highFiBg: FitGoColors.orangeFit,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: const Text('Nâng cấp'),
                    ),
                  ),
                ],
              ),
            )
          else
            WireframeDashedBox(
              enabled: isWf,
              borderRadius: 16,
              backgroundColor: Colors.white,
              strokeWidth: 1.5,
              padding: const EdgeInsets.all(13),
              highFiDecoration: BoxDecoration(
                color: FitGoColors.emeraldSoft,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: FitGoColors.emeraldFit.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.verified_rounded,
                    size: 20,
                    color: wf.ink(FitGoColors.emeraldDark),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Lộ trình cá nhân hóa cho $firstName',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: wf.ink(FitGoColors.navyFit),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          store.profile.hasBodyProfile
                              ? 'Mục tiêu: ${store.profile.goal} · ${formatPoints(store.profile.targetKcal!)} kcal/ngày · Đạm ~${store.profile.targetProteinG ?? 0}g'
                              : 'Mục tiêu: ${store.profile.goal} · Nhập chỉ số cơ thể để tính calo cá nhân.',
                          style: TextStyle(
                            fontSize: 11,
                            color: wf.muted(FitGoColors.slateText),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!store.profile.hasBodyProfile) ...[
                    const SizedBox(width: 6),
                    TextButton(
                      onPressed: widget.onOpenNutrition,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 30),
                      ),
                      child: Text(
                        'Nhập hồ sơ',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: wf.ink(FitGoColors.emeraldDark),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 12),

          // 4. Navy Discipline Streak Card
          WireframeDashedBox(
            enabled: isWf,
            borderRadius: 22,
            backgroundColor: WireframeColors.surface,
            strokeWidth: 1.6,
            padding: const EdgeInsets.all(16),
            highFiDecoration: BoxDecoration(
              color: FitGoColors.navyFit,
              borderRadius: BorderRadius.circular(22),
              boxShadow: FitGoColors.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CHUỖI KỶ LUẬT',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: isWf
                                  ? WireframeColors.inkMuted
                                  : const Color(0xFF94A3B8),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  '${store.streakDays} ngày liên tiếp',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: wf.headingFont,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color:
                                        isWf ? WireframeColors.ink : Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 5),
                              Icon(
                                Icons.local_fire_department_rounded,
                                size: 17,
                                color: isWf
                                    ? WireframeColors.ink
                                    : FitGoColors.orangeFit,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isWf
                            ? Colors.white
                            : FitGoColors.emeraldFit.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isWf
                              ? WireframeColors.dashedBorder
                              : FitGoColors.emeraldFit.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        store.isPremium ? 'x2 FitPoints' : '1x FitPoints',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: isWf
                              ? WireframeColors.ink
                              : FitGoColors.emeraldFit,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (var i = 0; i < weekDays.length; i++) ...[
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: i < activeDayCount
                                ? (isWf
                                    ? Colors.white
                                    : FitGoColors.emeraldFit)
                                : (isWf
                                    ? WireframeColors.canvas
                                    : const Color(0xFF1E293B)),
                            borderRadius: BorderRadius.circular(10),
                            border: isWf
                                ? Border.all(
                                    color: WireframeColors.dashedBorder,
                                  )
                                : null,
                          ),
                          child: Column(
                            children: [
                              Text(
                                weekDays[i],
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: i < activeDayCount
                                      ? (isWf
                                          ? WireframeColors.ink
                                          : Colors.white)
                                      : (isWf
                                          ? WireframeColors.inkMuted
                                          : const Color(0xFF94A3B8)),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Icon(
                                i < activeDayCount
                                    ? Icons.check_rounded
                                    : Icons.remove_rounded,
                                size: 12,
                                color: i < activeDayCount
                                    ? (isWf
                                        ? WireframeColors.ink
                                        : Colors.white)
                                    : (isWf
                                        ? WireframeColors.inkMuted
                                        : const Color(0xFF64748B)),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (i < weekDays.length - 1) const SizedBox(width: 5),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Hạn mức thưởng hôm nay',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: isWf
                              ? WireframeColors.inkMuted
                              : const Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '${formatPoints(store.dailyEarnedPoints)} / ${formatPoints(store.dailyCap)} FitPoints',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: isWf ? WireframeColors.ink : Colors.white,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: capRatio,
                    minHeight: 6,
                    backgroundColor: isWf
                        ? WireframeColors.canvas
                        : const Color(0xFF1E293B),
                    color: isWf ? WireframeColors.ink : FitGoColors.emeraldFit,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 5. Today's Featured Exercises (3 exercises)
          Text(
            'Bài tập hôm nay',
            style: TextStyle(
              fontFamily: wf.headingFont,
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: wf.ink(FitGoColors.navyFit),
            ),
          ),
          const SizedBox(height: 8),
          for (final ex in todayFeatured) ...[
            _ExerciseActionTile(
              exercise: ex,
              isWireframe: isWf,
              onTap: () => widget.onStartExercise(ex),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),

          // 6. Exercise Selector by 4 Muscle Groups (2x2 Grid + Expandable 3 Exercises)
          Text(
            'Lựa chọn bài tập',
            style: TextStyle(
              fontFamily: wf.headingFont,
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: wf.ink(FitGoColors.navyFit),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Chọn nhóm cơ để mở danh sách 12 bài tập AI Pose chuẩn kỹ thuật',
            style: TextStyle(
              fontSize: 11.5,
              color: wf.muted(FitGoColors.slateMuted),
            ),
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.35,
            children: ExerciseGroupCode.values.map((group) {
              final isExpanded = _expandedGroup == group;
              final count = store.exercisesForGroup(group).length;
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  setState(() {
                    _expandedGroup = isExpanded ? null : group;
                  });
                },
                child: WireframeDashedBox(
                  enabled: isWf && isExpanded,
                  borderRadius: 14,
                  backgroundColor: Colors.white,
                  strokeWidth: 1.6,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  highFiDecoration: BoxDecoration(
                    color: isExpanded ? FitGoColors.emeraldSoft : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isExpanded
                          ? FitGoColors.emeraldFit
                          : FitGoColors.slateBorder,
                      width: isExpanded ? 1.5 : 1,
                    ),
                    boxShadow: FitGoColors.cardShadow,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: isWf
                              ? WireframeColors.surface
                              : (isExpanded
                                  ? FitGoColors.emeraldFit
                                  : FitGoColors.slateBg),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          _groupIcon(group),
                          size: 18,
                          color: isWf
                              ? WireframeColors.ink
                              : (isExpanded
                                  ? Colors.white
                                  : FitGoColors.navyFit),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              group.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: wf.ink(FitGoColors.navyFit),
                              ),
                            ),
                            Text(
                              '$count bài tập',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: wf.muted(FitGoColors.slateMuted),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        isExpanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 18,
                        color: wf.muted(FitGoColors.slateMuted),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),

          if (_expandedGroup != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isWf ? Colors.white : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: wf.border(FitGoColors.slateBorder),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(
                      'Nhóm ${_expandedGroup!.label}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: wf.ink(FitGoColors.navyFit),
                      ),
                    ),
                  ),
                  for (final ex in store.exercisesForGroup(_expandedGroup!)) ...[
                    _ExerciseActionTile(
                      exercise: ex,
                      isWireframe: isWf,
                      onTap: () => widget.onStartExercise(ex),
                    ),
                    const SizedBox(height: 6),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ExerciseActionTile extends StatelessWidget {
  const _ExerciseActionTile({
    required this.exercise,
    required this.isWireframe,
    required this.onTap,
  });

  final ExerciseItem exercise;
  final bool isWireframe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final wf = WireframeStyle(isWireframe);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: wf.border(FitGoColors.slateBorder),
          ),
          boxShadow: isWireframe ? null : FitGoColors.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: wf.softSurface(FitGoColors.emeraldSoft),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(
                exercise.videoUrl != null
                    ? Icons.play_circle_fill_rounded
                    : Icons.sports_gymnastics_rounded,
                size: 19,
                color: wf.ink(FitGoColors.emeraldDark),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: wf.ink(FitGoColors.navyFit),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${exercise.groupName} · ${exercise.prescription} · ${exercise.targetMuscles}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: wf.muted(FitGoColors.slateMuted),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: wf.softSurface(FitGoColors.emeraldFit),
                borderRadius: BorderRadius.circular(9),
                border: isWireframe
                    ? Border.all(color: WireframeColors.dashedBorder)
                    : null,
              ),
              child: Text(
                'Tập AI',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isWireframe ? WireframeColors.ink : Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
