import 'package:material_ui/material_ui.dart';
import '../data/seed_data.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';
import '../widgets/wireframe_primitives.dart';

class NutritionSocialScreen extends StatelessWidget {
  const NutritionSocialScreen({super.key, required this.store});

  final FitGoStateStore store;

  @override
  Widget build(BuildContext context) {
    final meal = FitGoSeedData.dinnerSuggestion;
    final leaderboard = store.leaderboardEntries;
    final wf = WireframeStyle(store.isWireframeMode);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Dinh dưỡng & Cộng đồng Gym',
          style: TextStyle(
            fontFamily: wf.headingFont,
            fontFamilyFallback: wf.fallback,
            fontWeight: FontWeight.w800,
            fontSize: 17.5,
            color: wf.ink(FitGoColors.navyFit),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Thực đơn món Việt dễ tìm & Bảng xếp hạng kỷ luật tại ${store.leaderboardGymName}.',
          style: TextStyle(
            fontSize: 12,
            color: wf.muted(FitGoColors.slateMuted),
          ),
        ),
        const SizedBox(height: 14),

        // Macro Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: wf.cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.restaurant,
                          size: 16,
                          color: wf.accent(FitGoColors.emeraldFit),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Mục tiêu Dinh dưỡng hôm nay',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: wf.headingFont,
                              fontFamilyFallback: wf.fallback,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: wf.ink(FitGoColors.navyFit),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${formatPoints(store.currentCalories)} / 2.100 kcal',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: wf.ink(FitGoColors.emeraldDark),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _MacroBox(
                    label: 'Protein',
                    value: '${store.currentProtein} / 140g',
                    bg: FitGoColors.emeraldSoft,
                    fg: FitGoColors.emeraldDark,
                    wf: wf,
                  ),
                  const SizedBox(width: 8),
                  _MacroBox(
                    label: 'Carbs',
                    value: '${store.currentCarbs} / 220g',
                    bg: FitGoColors.orangeSoft,
                    fg: FitGoColors.orangeFit,
                    wf: wf,
                  ),
                  const SizedBox(width: 8),
                  _MacroBox(
                    label: 'Fat',
                    value: '${store.currentFat} / 55g',
                    bg: const Color(0xFFEFF6FF),
                    fg: const Color(0xFF1D4ED8),
                    wf: wf,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: FitGoColors.slateBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: wf.border(FitGoColors.slateBorder)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            meal.tag,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: wf.ink(FitGoColors.orangeFit),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            meal.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                              color: wf.ink(FitGoColors.navyFit),
                            ),
                          ),
                          Text(
                            '${meal.calories} kcal • ${meal.proteinGrams}g Protein',
                            style: TextStyle(
                              fontSize: 11,
                              color: wf.muted(FitGoColors.slateMuted),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    WireframeDashedBox(
                      enabled: wf.enabled,
                      borderRadius: 12,
                      strokeWidth: 1.4,
                      child: ElevatedButton(
                        onPressed: store.mealLogged
                            ? null
                            : () {
                                if (store.logSuggestedMeal()) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    wf.snackBar(
                                      'Đã ghi nhận bữa ăn (+520 kcal, +45g Protein)!',
                                      highFiBg: FitGoColors.emeraldFit,
                                    ),
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: wf.enabled
                              ? Colors.transparent
                              : FitGoColors.emeraldFit,
                          foregroundColor:
                              wf.enabled ? WireframeColors.ink : Colors.white,
                          disabledBackgroundColor: wf.enabled
                              ? const Color(0xFFE2E8F0)
                              : null,
                          disabledForegroundColor: wf.enabled
                              ? WireframeColors.dashedBorder
                              : null,
                          elevation: 0,
                          shadowColor: Colors.transparent,
                          side: BorderSide.none,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                        ),
                        child: Text(
                          store.mealLogged ? 'Đã ghi' : '+ Ghi nhận',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Live Gym Leaderboard Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: wf.cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(
                          Icons.emoji_events_outlined,
                          color: wf.accent(FitGoColors.orangeFit),
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'BXH Kỷ Luật • ${store.leaderboardGymName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: wf.headingFont,
                              fontFamilyFallback: wf.fallback,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: wf.ink(FitGoColors.navyFit),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: store.isLoadingLeaderboard
                        ? null
                        : () => store.loadLeaderboard(),
                    tooltip: 'Làm mới bảng xếp hạng',
                    icon: Icon(
                      Icons.refresh,
                      size: 18,
                      color: store.isLoadingLeaderboard
                          ? wf.muted(FitGoColors.slateMuted)
                          : wf.ink(FitGoColors.emeraldDark),
                    ),
                  ),
                ],
              ),
              Text(
                'Nguồn dữ liệu: ${store.leaderboardSource == 'redis' ? 'Redis Cache (Realtime)' : store.leaderboardSource == 'postgres' ? 'PostgreSQL 16' : 'Dự phòng cục bộ'}',
                style: TextStyle(
                  fontSize: 10.5,
                  color: wf.muted(FitGoColors.slateMuted),
                ),
              ),
              const SizedBox(height: 10),
              ...leaderboard.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: WireframeDashedBox(
                    enabled: wf.enabled && entry.isCurrentUser,
                    borderRadius: 14,
                    strokeWidth: 1.5,
                    padding: const EdgeInsets.all(10),
                    highFiDecoration: BoxDecoration(
                      color: wf.enabled
                          ? FitGoColors.slateBg
                          : (entry.isCurrentUser
                              ? FitGoColors.emeraldSoft
                              : entry.rank == 1
                                  ? const Color(0xFFFFFBEB)
                                  : FitGoColors.slateBg),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: wf.enabled
                            ? WireframeColors.cardBorder
                            : (entry.isCurrentUser
                                ? FitGoColors.emeraldFit
                                : entry.rank == 1
                                    ? const Color(0xFFFDE68A)
                                    : FitGoColors.slateBorder),
                        width: entry.isCurrentUser ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: wf.enabled
                                ? Colors.white
                                : (entry.rank == 1
                                    ? const Color(0xFFF59E0B)
                                    : entry.isCurrentUser
                                        ? FitGoColors.emeraldFit
                                        : FitGoColors.slateMuted),
                            border: wf.enabled
                                ? Border.all(
                                    color: WireframeColors.dashedBorder,
                                  )
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${entry.rank}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: wf.enabled
                                  ? WireframeColors.ink
                                  : Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.isCurrentUser
                                    ? '${entry.name} (Bạn)'
                                    : entry.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                  color: wf.ink(FitGoColors.navyFit),
                                ),
                              ),
                              Text(
                                'Chuỗi ${entry.streakDays} ngày${entry.aiAccuracy > 0 ? ' • AI ${entry.aiAccuracy}%' : ''}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: wf.muted(FitGoColors.slateMuted),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${formatPoints(entry.points)} đ',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            color: wf.ink(
                              entry.isCurrentUser
                                  ? FitGoColors.emeraldDark
                                  : FitGoColors.orangeFit,
                            ),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MacroBox extends StatelessWidget {
  const _MacroBox({
    required this.label,
    required this.value,
    required this.bg,
    required this.fg,
    required this.wf,
  });

  final String label;
  final String value;
  final Color bg;
  final Color fg;
  final WireframeStyle wf;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: WireframeDashedBox(
        enabled: wf.enabled,
        borderRadius: 12,
        strokeWidth: 1.3,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        highFiDecoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: wf.muted(FitGoColors.slateMuted),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: wf.headingFont,
                fontFamilyFallback: wf.fallback,
                fontWeight: FontWeight.w800,
                fontSize: 11.5,
                color: wf.ink(fg),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
