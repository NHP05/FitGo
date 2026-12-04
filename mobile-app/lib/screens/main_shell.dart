import 'package:material_ui/material_ui.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';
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
            child: IndexedStack(
              index: _currentIndex,
              children: screens,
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

class _DesktopDemoTopBar extends StatelessWidget {
  const _DesktopDemoTopBar({
    required this.store,
    required this.currentIndex,
    required this.onSelectTab,
  });

  final FitGoStateStore store;
  final int currentIndex;
  final ValueChanged<int> onSelectTab;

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
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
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
                          ? 'API :4000 Connected'
                          : 'API Offline (Demo Mode)',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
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
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () {
                  store.resetDemo();
                  onSelectTab(0);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Đã đặt lại dữ liệu Demo FitGo.'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF475569)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: const Size(0, 30),
                ),
                icon: const Icon(Icons.restart_alt, size: 15),
                label: const Text(
                  'Reset Demo',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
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
              icon: Icons.verified_user_outlined,
              label: 'Kích hoạt',
              selected: currentIndex == 0,
              onTap: () => onTap(0),
            ),
            _NavItem(
              icon: Icons.calendar_today_outlined,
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
                    Container(
                      width: 44,
                      height: 36,
                      decoration: BoxDecoration(
                        color: currentIndex == 2
                            ? FitGoColors.emeraldFit
                            : FitGoColors.orangeFit,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.center_focus_strong,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'AI Pose',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: currentIndex == 2
                            ? FitGoColors.emeraldFit
                            : FitGoColors.orangeFit,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _NavItem(
              icon: Icons.restaurant_menu_outlined,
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
