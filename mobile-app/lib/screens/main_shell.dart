import 'package:material_ui/material_ui.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';
import '../widgets/auth_modal.dart';
import 'activation_screen.dart';
import 'ai_pose_screen.dart';
import 'nutrition_social_screen.dart';
import 'reward_hub_screen.dart';
import 'workout_plan_screen.dart';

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

        final isWideDesktop = MediaQuery.sizeOf(context).width > 500;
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

        // Responsive Desktop Presentation Shell (maxWidth: 412px)
        return Scaffold(
          backgroundColor: const Color(0xFFE2E8F0),
          body: SafeArea(
            child: Column(
              children: [
                _DesktopDemoTopBar(
                  store: widget.store,
                  currentIndex: _currentIndex,
                  onSelectTab: _switchTab,
                  onResetDemo: _handleResetDemo,
                ),
                Expanded(
                  child: Center(
                    child: Container(
                      width: 412,
                      margin: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: FitGoColors.slateBg,
                        borderRadius: BorderRadius.circular(36),
                        border: Border.all(
                          color: FitGoColors.navyFit,
                          width: 8,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x2A0F172A),
                            blurRadius: 28,
                            offset: Offset(0, 14),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: appScaffold,
                    ),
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
    required this.currentIndex,
    required this.onSelectTab,
    required this.onResetDemo,
  });

  final FitGoStateStore store;
  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onResetDemo;

  @override
  Widget build(BuildContext context) {
    final health = store.apiHealth;
    return Container(
      width: double.infinity,
      color: FitGoColors.navyFit,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/fitgo-logo.png',
                height: 28,
                width: 28,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.fitness_center,
                  color: FitGoColors.emeraldFit,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'FitGo — Ứng dụng Hội viên',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => store.refreshHealth(),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: health.online
                          ? FitGoColors.emeraldFit
                          : FitGoColors.orangeFit,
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
                            : 'Backend Offline — Dự phòng',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: FitGoColors.orangeSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${store.fitPoints} FitPoints',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: FitGoColors.orangeFit,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => showFitGoAuthDialog(context, store),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF475569)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: const Size(0, 30),
                ),
                icon: Icon(
                  store.isAuthenticated
                      ? Icons.verified_user
                      : Icons.login_rounded,
                  size: 14,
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
              OutlinedButton.icon(
                onPressed: store.isResettingDemo ? null : onResetDemo,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF475569)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: const Size(0, 30),
                ),
                icon: const Icon(Icons.restart_alt, size: 15),
                label: Text(
                  store.isResettingDemo ? 'Đang đặt lại…' : 'Reset Demo',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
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
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: FitGoColors.slateBorder),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: SafeArea(
        top: false,
        child: Row(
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
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => onTap(2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Transform.translate(
                      offset: const Offset(0, -10),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: currentIndex == 2
                              ? FitGoColors.emeraldFit
                              : FitGoColors.orangeFit,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white, width: 3.5),
                          boxShadow: [
                            BoxShadow(
                              color: (currentIndex == 2
                                      ? FitGoColors.emeraldFit
                                      : FitGoColors.orangeFit)
                                  .withValues(alpha: 0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.center_focus_strong,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: const Offset(0, -6),
                      child: Text(
                        'AI Pose',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: currentIndex == 2
                              ? FitGoColors.emeraldFit
                              : FitGoColors.orangeFit,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
      ),
    );
  }
}

class _PhoneStatusBar extends StatelessWidget {
  const _PhoneStatusBar({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final fg = isDark ? Colors.white : FitGoColors.navyFit;
    return Container(
      color: isDark ? FitGoColors.navyFit : FitGoColors.slateBg,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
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
            width: 92,
            height: 20,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF020617) : FitGoColors.navyFit,
              borderRadius: BorderRadius.circular(999),
            ),
            alignment: Alignment.centerRight,
            child: Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                color: FitGoColors.emeraldFit,
                shape: BoxShape.circle,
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
        selected ? FitGoColors.emeraldFit : FitGoColors.slateMuted;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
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
