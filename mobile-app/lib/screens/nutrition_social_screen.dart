import 'package:material_ui/material_ui.dart';
import '../data/seed_data.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';

class NutritionSocialScreen extends StatelessWidget {
  const NutritionSocialScreen({super.key, required this.store});

  final FitGoStateStore store;

  @override
  Widget build(BuildContext context) {
    final meal = FitGoSeedData.dinnerSuggestion;
    final leaderboard = store.leaderboardEntries;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Dinh dưỡng & Cộng đồng Gym',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: FitGoColors.navyFit,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Thực đơn món Việt dễ tìm & Bảng xếp hạng kỷ luật tại ${store.leaderboardGymName}.',
          style: const TextStyle(fontSize: 12, color: FitGoColors.slateMuted),
        ),
        const SizedBox(height: 14),

        // Macro Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A0F172A),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
            border: Border.all(color: FitGoColors.slateBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.restaurant,
                        size: 16,
                        color: FitGoColors.emeraldFit,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Mục tiêu Dinh dưỡng hôm nay',
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: FitGoColors.navyFit,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${store.currentCalories} / 2.100 kcal',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: FitGoColors.emeraldDark,
                      fontFeatures: [FontFeature.tabularFigures()],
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
                  ),
                  const SizedBox(width: 8),
                  _MacroBox(
                    label: 'Carbs',
                    value: '${store.currentCarbs} / 220g',
                    bg: FitGoColors.orangeSoft,
                    fg: FitGoColors.orangeFit,
                  ),
                  const SizedBox(width: 8),
                  _MacroBox(
                    label: 'Fat',
                    value: '${store.currentFat} / 55g',
                    bg: const Color(0xFFEFF6FF),
                    fg: const Color(0xFF1D4ED8),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: FitGoColors.slateBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: FitGoColors.slateBorder),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            meal.tag,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: FitGoColors.orangeFit,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            meal.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                              color: FitGoColors.navyFit,
                            ),
                          ),
                          Text(
                            '${meal.calories} kcal • ${meal.proteinGrams}g Protein',
                            style: const TextStyle(
                              fontSize: 11,
                              color: FitGoColors.slateMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: store.mealLogged
                          ? null
                          : () {
                              if (store.logSuggestedMeal()) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Đã ghi nhận bữa ăn (+520 kcal, +45g Protein)!',
                                    ),
                                    backgroundColor: FitGoColors.emeraldFit,
                                  ),
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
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
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A0F172A),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
            border: Border.all(color: FitGoColors.slateBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.emoji_events_outlined,
                          color: FitGoColors.orangeFit,
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'BXH Kỷ Luật • ${store.leaderboardGymName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Montserrat',
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: FitGoColors.navyFit,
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
                          ? FitGoColors.slateMuted
                          : FitGoColors.emeraldDark,
                    ),
                  ),
                ],
              ),
              Text(
                'Nguồn dữ liệu: ${store.leaderboardSource == 'redis' ? 'Redis Cache (Realtime)' : store.leaderboardSource == 'postgres' ? 'PostgreSQL 16' : 'Dự phòng cục bộ'}',
                style: const TextStyle(
                  fontSize: 10.5,
                  color: FitGoColors.slateMuted,
                ),
              ),
              const SizedBox(height: 10),
              ...leaderboard.map(
                (entry) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: entry.isCurrentUser
                        ? FitGoColors.emeraldSoft
                        : entry.rank == 1
                            ? const Color(0xFFFFFBEB)
                            : FitGoColors.slateBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: entry.isCurrentUser
                          ? FitGoColors.emeraldFit
                          : entry.rank == 1
                              ? const Color(0xFFFDE68A)
                              : FitGoColors.slateBorder,
                      width: entry.isCurrentUser ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 13,
                        backgroundColor: entry.rank == 1
                            ? const Color(0xFFF59E0B)
                            : entry.isCurrentUser
                                ? FitGoColors.emeraldFit
                                : FitGoColors.slateMuted,
                        child: Text(
                          '${entry.rank}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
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
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                                color: FitGoColors.navyFit,
                              ),
                            ),
                            Text(
                              'Chuỗi ${entry.streakDays} ngày${entry.aiAccuracy > 0 ? ' • AI ${entry.aiAccuracy}%' : ''}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: FitGoColors.slateMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${entry.points} FitPoints',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: entry.isCurrentUser
                              ? FitGoColors.emeraldDark
                              : FitGoColors.orangeFit,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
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
  });

  final String label;
  final String value;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: FitGoColors.slateMuted,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: fg,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
