import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';
import '../utils/url_opener.dart';
import '../widgets/auth_modal.dart';
import '../widgets/fitgo_logo_mark.dart';
import 'activation_screen.dart';
import 'ai_pose_screen.dart';
import 'nutrition_social_screen.dart';
import 'reward_hub_screen.dart';
import 'workout_plan_screen.dart';

const String _webPortalDemoUrl = 'http://localhost:3000';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.store});

  final FitGoStateStore store;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  void _switchTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  Future<void> _handleResetDemo() async {
    final res = await widget.store.resetDemoRemote();
    if (!mounted) return;
    _switchTab(0);
    if (res.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Đã đặt lại dữ liệu Demo trên PostgreSQL (1.250 FitPoints, FITGOGYM26 sẵn sàng).',
          ),
          backgroundColor: FitGoColors.emeraldFit,
          duration: Duration(seconds: 3),
        ),
      );
    } else {
      widget.store.resetDemo();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.errorMessage ?? 'Đã khôi phục dữ liệu cục bộ (Chế độ Dự phòng).',
          ),
          backgroundColor: FitGoColors.orangeFit,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final screens = [
          ActivationScreen(
            store: widget.store,
            onNavigateTab: _switchTab,
          ),
          WorkoutPlanScreen(
            store: widget.store,
            onStartAiPose: () => _switchTab(2),
            onOpenRewards: () => _switchTab(4),
          ),
          AiPoseScreen(
            store: widget.store,
            isActive: _currentIndex == 2,
          ),
          NutritionSocialScreen(store: widget.store),
          RewardHubScreen(store: widget.store),
        ];

        final viewportWidth = MediaQuery.sizeOf(context).width;
        final isWideDesktop = viewportWidth >= 640;

        final appScaffold = Scaffold(
          backgroundColor: _currentIndex == 2
              ? FitGoColors.navyFit
              : FitGoColors.slateBg,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                if (isWideDesktop)
                  _PhoneStatusBar(isDark: _currentIndex == 2),
                if (!widget.store.apiHealth.online && _currentIndex != 2)
                  _OfflineBanner(store: widget.store),
                Expanded(
                  child: IndexedStack(
                    index: _currentIndex,
                    children: screens,
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: _FitGoBottomNav(
            currentIndex: _currentIndex,
            onTap: _switchTab,
          ),
        );

        if (!isWideDesktop) {
          return appScaffold;
        }

        // Responsive Desktop Presentation Shell (390px wide, height adapts cleanly to 768p/1080p)
        return Scaffold(
          backgroundColor: const Color(0xFFE2E8F0),
          body: SafeArea(
            child: Column(
              children: [
                _DesktopDemoTopBar(
                  store: widget.store,
                  onResetDemo: _handleResetDemo,
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final maxAvailableHeight =
                          math.max(420.0, constraints.maxHeight - 24.0);
                      final shellHeight =
                          math.min(780.0, maxAvailableHeight);

                      return Center(
                        child: Container(
                          width: 390,
                          height: shellHeight,
                          decoration: BoxDecoration(
                            color: FitGoColors.navyFit,
                            borderRadius: BorderRadius.circular(44),
                            border: Border.all(
                              color: FitGoColors.navyFit,
                              width: 10,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x2E0F172A),
                                blurRadius: 32,
                                offset: Offset(0, 16),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(34),
                            child: appScaffold,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.store});

  final FitGoStateStore store;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: FitGoColors.orangeSoft,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 16,
            color: FitGoColors.orangeFit,
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Backend Offline — Chế độ Dự phòng',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: FitGoColors.navyFit,
              ),
            ),
          ),
          TextButton(
            onPressed: () => store.refreshHealth(),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 26),
            ),
            child: const Text(
              'Thử kết nối lại',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: FitGoColors.orangeFit,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DesktopDemoTopBar extends StatelessWidget {
  const _DesktopDemoTopBar({
    required this.store,
    required this.onResetDemo,
  });

  final FitGoStateStore store;
  final VoidCallback onResetDemo;

  @override
  Widget build(BuildContext context) {
    final health = store.apiHealth;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: FitGoColors.navyFit,
        border: Border(
          bottom: BorderSide(color: Color(0xFF1E293B)),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              // Left Brand Block matching Web Portal 100%
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const FitGoLogoMark(size: 40),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const FitGoBrandWordmark(fontSize: 18),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: FitGoColors.emeraldFit
                                  .withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: FitGoColors.emeraldFit
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: const Text(
                              'Mobile App (Hội viên)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: FitGoColors.emeraldFit,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        '“Tập có kỷ luật – Nhận quà mỗi ngày”',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // Right Action Pills (uniform 36px height, rounded-xl)
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // FitPoints Flame Pill
                  Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF334155)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.local_fire_department_rounded,
                          size: 16,
                          color: FitGoColors.orangeFit,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${formatPoints(store.fitPoints)} FitPoints',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // API Health Pill
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => store.refreshHealth(),
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: health.online
                              ? FitGoColors.emeraldFit.withValues(alpha: 0.5)
                              : FitGoColors.orangeFit.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: health.online
                                  ? FitGoColors.emeraldFit
                                  : FitGoColors.orangeFit,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            health.online
                                ? 'API :4000 Kết nối'
                                : 'Backend Offline',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Open Web Portal Button
                  SizedBox(
                    height: 36,
                    child: ElevatedButton.icon(
                      onPressed: () => openExternalUrl(_webPortalDemoUrl),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: FitGoColors.emeraldFit,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.dashboard_outlined, size: 15),
                      label: const Text(
                        'Mở Web Portal',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                  // Account Switcher Button
                  SizedBox(
                    height: 36,
                    child: OutlinedButton.icon(
                      onPressed: () => showFitGoAuthDialog(context, store),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: const Color(0xFF1E293B),
                        side: const BorderSide(color: Color(0xFF334155)),
                        padding: const EdgeInsets.symmetric(horizontal: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: Icon(
                        store.isAuthenticated
                            ? Icons.verified_user_outlined
                            : Icons.login_rounded,
                        size: 15,
                        color: FitGoColors.emeraldFit,
                      ),
                      label: Text(
                        store.isAuthenticated
                            ? store.profile.fullName
                            : 'Đăng nhập',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                  // Reset Demo Button
                  SizedBox(
                    height: 36,
                    child: OutlinedButton.icon(
                      onPressed: store.isResettingDemo ? null : onResetDemo,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: const Color(0xFF1E293B),
                        side: const BorderSide(color: Color(0xFF475569)),
                        padding: const EdgeInsets.symmetric(horizontal: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(
                        Icons.restart_alt,
                        size: 15,
                        color: FitGoColors.orangeFit,
                      ),
                      label: Text(
                        store.isResettingDemo ? 'Đang đặt lại…' : 'Reset Demo',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FitGoBottomNav extends StatelessWidget {
  const _FitGoBottomNav({
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final isAiSelected = currentIndex == 2;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: FitGoColors.slateBorder, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Row(
                children: [
                  _NavItem(
                    icon: Icons.verified_outlined,
                    label: 'Kích hoạt',
                    selected: currentIndex == 0,
                    onTap: () => onTap(0),
                  ),
                  _NavItem(
                    icon: Icons.home_outlined,
                    label: 'Lộ trình',
                    selected: currentIndex == 1,
                    onTap: () => onTap(1),
                  ),
                  const Expanded(child: SizedBox.shrink()),
                  _NavItem(
                    icon: Icons.restaurant_outlined,
                    label: 'Dinh dưỡng',
                    selected: currentIndex == 3,
                    onTap: () => onTap(3),
                  ),
                  _NavItem(
                    icon: Icons.card_giftcard_outlined,
                    label: 'Đổi quà',
                    selected: currentIndex == 4,
                    onTap: () => onTap(4),
                  ),
                ],
              ),
              // Floating center AI Pose button (-14px above nav bar)
              Positioned(
                top: -14,
                left: 0,
                right: 0,
                child: Center(
                  child: Semantics(
                    button: true,
                    selected: isAiSelected,
                    label: 'AI Pose',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => onTap(2),
                      child: SizedBox(
                        width: 68,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: FitGoColors.orangeFit,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 4,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: (isAiSelected
                                            ? FitGoColors.emeraldFit
                                            : FitGoColors.orangeFit)
                                        .withValues(alpha: 0.38),
                                    blurRadius: 14,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.center_focus_strong,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'AI Pose',
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: isAiSelected
                                    ? FitGoColors.emeraldFit
                                    : FitGoColors.orangeFit,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhoneStatusBar extends StatefulWidget {
  const _PhoneStatusBar({required this.isDark});

  final bool isDark;

  @override
  State<_PhoneStatusBar> createState() => _PhoneStatusBarState();
}

class _PhoneStatusBarState extends State<_PhoneStatusBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
      lowerBound: 0.45,
      upperBound: 1.0,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.isDark ? Colors.white : FitGoColors.navyFit;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      color: widget.isDark ? FitGoColors.navyFit : FitGoColors.slateBg,
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '09:41',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Container(
            width: 96,
            height: 20,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: widget.isDark
                  ? const Color(0xFF020617)
                  : FitGoColors.navyFit,
              borderRadius: BorderRadius.circular(999),
            ),
            alignment: Alignment.centerRight,
            child: FadeTransition(
              opacity: _pulseController,
              child: Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: FitGoColors.emeraldFit,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.wifi, size: 14, color: fg),
              const SizedBox(width: 5),
              const Icon(
                Icons.battery_charging_full,
                size: 16,
                color: FitGoColors.emeraldFit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color =
        selected ? FitGoColors.emeraldFit : const Color(0xFF94A3B8);
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
