import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';
import '../utils/url_opener.dart';
import '../widgets/auth_modal.dart';
import '../widgets/fitgo_logo_mark.dart';
import '../widgets/wireframe_primitives.dart';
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

  void _handleToggleWireframe() {
    widget.store.toggleWireframeMode();
    final isWf = widget.store.isWireframeMode;
    final wf = WireframeStyle(isWf);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        wf.snackBar(
          isWf
              ? 'Đã bật Low-Fi Wireframe — Hiển thị khung xương bố cục phục vụ đối chiếu thiết kế Chương 3.'
              : 'Đã bật High-Fi UI — Hiển thị đầy đủ màu sắc Design System & nhận diện FitGo.',
          highFiBg: isWf ? FitGoColors.navyFit : FitGoColors.emeraldFit,
        ),
      );
  }

  Future<void> _handleResetDemo() async {
    final res = await widget.store.resetDemoRemote();
    if (!mounted) return;
    _switchTab(0);
    final wf = WireframeStyle(widget.store.isWireframeMode);
    if (res.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        wf.snackBar(
          'Đã đặt lại dữ liệu Demo trên PostgreSQL (1.250 FitPoints, FITGOGYM26 sẵn sàng).',
          highFiBg: FitGoColors.emeraldFit,
        ),
      );
    } else {
      widget.store.resetDemo();
      ScaffoldMessenger.of(context).showSnackBar(
        wf.snackBar(
          res.errorMessage ?? 'Đã khôi phục dữ liệu cục bộ (Chế độ Dự phòng).',
          highFiBg: FitGoColors.orangeFit,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final isWf = widget.store.isWireframeMode;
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
        final isDarkAiTab = _currentIndex == 2 && !isWf;

        final appScaffold = Scaffold(
          backgroundColor:
              isDarkAiTab ? FitGoColors.navyFit : FitGoColors.slateBg,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                if (isWideDesktop)
                  _PhoneStatusBar(
                    isDark: isDarkAiTab,
                    isWireframe: isWf,
                  )
                else
                  _CompactMobileFidelityBar(
                    isWireframe: isWf,
                    onToggleWireframe: _handleToggleWireframe,
                  ),
                if (!widget.store.apiHealth.online && _currentIndex != 2)
                  _OfflineBanner(store: widget.store, isWireframe: isWf),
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
            isWireframe: isWf,
            onTap: _switchTab,
          ),
        );

        if (!isWideDesktop) {
          return appScaffold;
        }

        // Responsive Desktop Presentation Shell (390px wide, height adapts cleanly to 768p/1080p)
        return Scaffold(
          backgroundColor: WireframeColors.canvas,
          body: SafeArea(
            child: Column(
              children: [
                _DesktopDemoTopBar(
                  store: widget.store,
                  onToggleWireframe: _handleToggleWireframe,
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

class _CompactMobileFidelityBar extends StatelessWidget {
  const _CompactMobileFidelityBar({
    required this.isWireframe,
    required this.onToggleWireframe,
  });

  final bool isWireframe;
  final VoidCallback onToggleWireframe;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isWireframe ? WireframeColors.surface : FitGoColors.navyFit,
        border: Border(
          bottom: BorderSide(
            color: isWireframe
                ? WireframeColors.dashedBorder
                : const Color(0xFF334155),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'FitGo Preview',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: isWireframe ? WireframeColors.ink : Colors.white,
            ),
          ),
          Semantics(
            button: true,
            toggled: isWireframe,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onToggleWireframe,
              child: WireframeDashedBox(
                enabled: isWireframe,
                borderRadius: 10,
                backgroundColor: Colors.white,
                strokeWidth: 1.4,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                highFiDecoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF475569)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.layers_outlined,
                      size: 14,
                      color: isWireframe
                          ? WireframeColors.ink
                          : FitGoColors.orangeFit,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isWireframe
                          ? 'Chế độ: Low-Fi Wireframe'
                          : 'Chế độ: High-Fi UI',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isWireframe ? WireframeColors.ink : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.store, required this.isWireframe});

  final FitGoStateStore store;
  final bool isWireframe;

  @override
  Widget build(BuildContext context) {
    final wf = WireframeStyle(isWireframe);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: wf.softSurface(FitGoColors.orangeSoft),
        border: isWireframe
            ? const Border(
                bottom: BorderSide(color: WireframeColors.dashedBorder),
              )
            : null,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      child: Row(
        children: [
          Icon(
            Icons.cloud_off_outlined,
            size: 16,
            color: wf.accent(FitGoColors.orangeFit),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Backend Offline — Chế độ Dự phòng',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: wf.ink(FitGoColors.navyFit),
              ),
            ),
          ),
          TextButton(
            onPressed: () => store.refreshHealth(),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 26),
            ),
            child: Text(
              'Thử kết nối lại',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: wf.accent(FitGoColors.orangeFit),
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
    required this.onToggleWireframe,
    required this.onResetDemo,
  });

  final FitGoStateStore store;
  final VoidCallback onToggleWireframe;
  final VoidCallback onResetDemo;

  @override
  Widget build(BuildContext context) {
    final health = store.apiHealth;
    final isWf = store.isWireframeMode;
    final portalHref =
        isWf ? '$_webPortalDemoUrl?mode=lowfi' : _webPortalDemoUrl;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isWf ? WireframeColors.surface : FitGoColors.navyFit,
        border: Border(
          bottom: BorderSide(
            color: isWf
                ? WireframeColors.dashedBorder
                : const Color(0xFF1E293B),
            width: isWf ? 2 : 1,
          ),
        ),
        boxShadow: isWf
            ? null
            : const [
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 10,
                  offset: Offset(0, 2),
                ),
              ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1320),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              // Left Brand Block aligned with Web Portal
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FitGoLogoMark(size: 40, wireframe: isWf),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FitGoBrandWordmark(fontSize: 18, wireframe: isWf),
                          const SizedBox(width: 8),
                          WireframeDashedBox(
                            enabled: isWf,
                            borderRadius: 999,
                            backgroundColor: Colors.white,
                            strokeWidth: 1.3,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            highFiDecoration: BoxDecoration(
                              color: FitGoColors.emeraldFit
                                  .withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: FitGoColors.emeraldFit
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              'Mobile App (Hội viên)',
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
                      const SizedBox(height: 3),
                      Text(
                        '“Tập có kỷ luật – Nhận quà mỗi ngày”',
                        style: TextStyle(
                          fontSize: 11,
                          color: isWf
                              ? WireframeColors.inkMuted
                              : const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // Right Action Pills (uniform 36px height)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // Fidelity Toggle (High-Fi <-> Low-Fi Wireframe)
                  Semantics(
                    button: true,
                    toggled: isWf,
                    label: isWf
                        ? 'Chế độ: Low-Fi Wireframe'
                        : 'Chế độ: High-Fi UI',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: onToggleWireframe,
                      child: WireframeDashedBox(
                        enabled: isWf,
                        borderRadius: 12,
                        backgroundColor: Colors.white,
                        strokeWidth: 1.5,
                        highFiDecoration: BoxDecoration(
                          color: const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF475569)),
                        ),
                        child: Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.layers_outlined,
                                size: 15,
                                color: isWf
                                    ? WireframeColors.ink
                                    : FitGoColors.orangeFit,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                isWf
                                    ? 'Chế độ: Low-Fi Wireframe'
                                    : 'Chế độ: High-Fi UI',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      isWf ? WireframeColors.ink : Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // FitPoints Flame Pill
                  WireframeDashedBox(
                    enabled: isWf,
                    borderRadius: 12,
                    backgroundColor: Colors.white,
                    strokeWidth: 1.4,
                    highFiDecoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF334155)),
                    ),
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.local_fire_department_rounded,
                            size: 15,
                            color: isWf
                                ? WireframeColors.ink
                                : FitGoColors.orangeFit,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${formatPoints(store.fitPoints)} FitPoints',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: isWf ? WireframeColors.ink : Colors.white,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // API Health Pill
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => store.refreshHealth(),
                    child: WireframeDashedBox(
                      enabled: isWf,
                      borderRadius: 12,
                      backgroundColor: Colors.white,
                      strokeWidth: 1.4,
                      highFiDecoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: health.online
                              ? FitGoColors.emeraldFit.withValues(alpha: 0.5)
                              : FitGoColors.orangeFit.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isWf
                                    ? WireframeColors.shellBorder
                                    : (health.online
                                        ? FitGoColors.emeraldFit
                                        : FitGoColors.orangeFit),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              health.online
                                  ? 'API :4000 Kết nối'
                                  : 'Backend Offline',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: isWf ? WireframeColors.ink : Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Open Web Portal Button (cross-app ?mode=lowfi sync)
                  WireframeDashedBox(
                    enabled: isWf,
                    borderRadius: 12,
                    backgroundColor: Colors.white,
                    strokeWidth: 1.5,
                    child: SizedBox(
                      height: 36,
                      child: ElevatedButton.icon(
                        onPressed: () => openExternalUrl(portalHref),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isWf
                              ? Colors.transparent
                              : FitGoColors.emeraldFit,
                          foregroundColor:
                              isWf ? WireframeColors.ink : Colors.white,
                          elevation: 0,
                          shadowColor: Colors.transparent,
                          side: BorderSide.none,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.dashboard_outlined, size: 15),
                        label: Text(
                          'Mở Web Portal',
                          style: TextStyle(
                            fontFamily: isWf
                                ? WireframeStyle.wireframeMonoFont
                                : 'Inter',
                            fontFamilyFallback: isWf
                                ? WireframeStyle.wireframeFallbackFonts
                                : null,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Account Switcher Button
                  WireframeDashedBox(
                    enabled: isWf,
                    borderRadius: 12,
                    backgroundColor: Colors.white,
                    strokeWidth: 1.4,
                    child: SizedBox(
                      height: 36,
                      child: OutlinedButton.icon(
                        onPressed: () => showFitGoAuthDialog(context, store),
                        style: OutlinedButton.styleFrom(
                          foregroundColor:
                              isWf ? WireframeColors.ink : Colors.white,
                          backgroundColor: isWf
                              ? Colors.transparent
                              : const Color(0xFF1E293B),
                          side: isWf
                              ? BorderSide.none
                              : const BorderSide(color: Color(0xFF334155)),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: Icon(
                          store.isAuthenticated
                              ? Icons.verified_user_outlined
                              : Icons.login_rounded,
                          size: 15,
                          color: isWf
                              ? WireframeColors.ink
                              : FitGoColors.emeraldFit,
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
                  ),

                  // Reset Demo Button
                  WireframeDashedBox(
                    enabled: isWf,
                    borderRadius: 12,
                    backgroundColor: Colors.white,
                    strokeWidth: 1.4,
                    child: SizedBox(
                      height: 36,
                      child: OutlinedButton.icon(
                        onPressed: store.isResettingDemo ? null : onResetDemo,
                        style: OutlinedButton.styleFrom(
                          foregroundColor:
                              isWf ? WireframeColors.ink : Colors.white,
                          backgroundColor: isWf
                              ? Colors.transparent
                              : const Color(0xFF1E293B),
                          side: isWf
                              ? BorderSide.none
                              : const BorderSide(color: Color(0xFF475569)),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: Icon(
                          Icons.restart_alt,
                          size: 15,
                          color: isWf
                              ? WireframeColors.ink
                              : FitGoColors.orangeFit,
                        ),
                        label: Text(
                          store.isResettingDemo
                              ? 'Đang đặt lại…'
                              : 'Reset Demo',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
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
    required this.isWireframe,
    required this.onTap,
  });

  final int currentIndex;
  final bool isWireframe;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final isAiSelected = currentIndex == 2;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: isWireframe
                ? WireframeColors.dashedBorder
                : FitGoColors.slateBorder,
            width: isWireframe ? 1.5 : 1,
          ),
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
                    isWireframe: isWireframe,
                    onTap: () => onTap(0),
                  ),
                  _NavItem(
                    icon: Icons.home_outlined,
                    label: 'Lộ trình',
                    selected: currentIndex == 1,
                    isWireframe: isWireframe,
                    onTap: () => onTap(1),
                  ),
                  const Expanded(child: SizedBox.shrink()),
                  _NavItem(
                    icon: Icons.restaurant_outlined,
                    label: 'Dinh dưỡng',
                    selected: currentIndex == 3,
                    isWireframe: isWireframe,
                    onTap: () => onTap(3),
                  ),
                  _NavItem(
                    icon: Icons.card_giftcard_outlined,
                    label: 'Đổi quà',
                    selected: currentIndex == 4,
                    isWireframe: isWireframe,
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
                              padding: EdgeInsets.all(isWireframe ? 3 : 0),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: WireframeDashedBox(
                                enabled: isWireframe,
                                borderRadius: 15,
                                backgroundColor: WireframeColors.surface,
                                strokeWidth: 2,
                                dashLength: 5,
                                gapLength: 3,
                                highFiDecoration: BoxDecoration(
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
                                child: SizedBox(
                                  width: isWireframe ? 42 : 48,
                                  height: isWireframe ? 42 : 48,
                                  child: Icon(
                                    Icons.center_focus_strong,
                                    color: isWireframe
                                        ? WireframeColors.ink
                                        : Colors.white,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'AI Pose',
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: isWireframe
                                    ? WireframeColors.ink
                                    : (isAiSelected
                                        ? FitGoColors.emeraldFit
                                        : FitGoColors.orangeFit),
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
  const _PhoneStatusBar({required this.isDark, required this.isWireframe});

  final bool isDark;
  final bool isWireframe;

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
    final useDark = widget.isDark && !widget.isWireframe;
    final fg = useDark ? Colors.white : FitGoColors.navyFit;
    final bg = useDark ? FitGoColors.navyFit : FitGoColors.slateBg;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      color: bg,
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '09:41',
            style: TextStyle(
              fontFamily: 'Inter',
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
              color: useDark ? const Color(0xFF020617) : FitGoColors.navyFit,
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
    required this.isWireframe,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool isWireframe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isWireframe
        ? (selected ? WireframeColors.ink : WireframeColors.dashedBorder)
        : (selected ? FitGoColors.emeraldFit : const Color(0xFF94A3B8));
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
