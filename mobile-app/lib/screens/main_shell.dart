import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/fitgo_models.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';
import '../utils/url_opener.dart';
import '../widgets/auth_modal.dart';
import '../widgets/fitgo_logo_mark.dart';
import '../widgets/wireframe_primitives.dart';
import 'account_screen.dart';
import 'ai_pose_screen.dart';
import 'home_screen.dart';
import 'nutrition_screen.dart';
import 'reward_hub_screen.dart';
import 'upgrade_screen.dart';

const String _webPortalDemoUrl = String.fromEnvironment(
  'FITGO_PORTAL_URL',
  defaultValue: 'http://localhost:3000',
);

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.store});

  final FitGoStateStore store;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0; // 0: Home, 1: AI Pose, 2: Dinh dưỡng, 3: Đổi quà, 4: Tài khoản
  bool _showingUpgrade = false;

  void _switchTab(int index) {
    setState(() {
      _showingUpgrade = false;
      _currentIndex = index;
    });
    if (index == 2 && widget.store.isPremium) {
      widget.store.loadNutritionData();
    } else if (index == 3) {
      widget.store.loadVouchers();
      widget.store.loadMyVouchers();
    }
  }

  void _openExerciseInAiPose(ExerciseItem exercise) {
    widget.store.selectExercise(exercise);
    setState(() {
      _showingUpgrade = false;
      _currentIndex = 1;
    });
  }

  void _openUpgradeScreen() {
    setState(() {
      _showingUpgrade = true;
    });
  }

  void _closeUpgradeScreen() {
    setState(() {
      _showingUpgrade = false;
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
              ? 'Đã bật Low-Fi Wireframe — Hiển thị khung xương bố cục.'
              : 'Đã bật High-Fi UI — Hiển thị đầy đủ màu sắc Design System FitGo.',
          highFiBg: isWf ? FitGoColors.navyFit : FitGoColors.emeraldFit,
        ),
      );
  }

  Future<void> _handleResetDemoQaOnly() async {
    final res = await widget.store.resetDemoRemote();
    if (!mounted) return;
    _switchTab(0);
    final wf = WireframeStyle(widget.store.isWireframeMode);
    ScaffoldMessenger.of(context).showSnackBar(
      wf.snackBar(
        res.success
            ? 'Đã khôi phục dữ liệu QA trên PostgreSQL.'
            : (res.errorMessage ?? 'Không thể đặt lại dữ liệu QA.'),
        highFiBg:
            res.success ? FitGoColors.emeraldFit : FitGoColors.orangeFit,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final isWf = store.isWireframeMode;
        final isAiUnlockedTab = _currentIndex == 1 &&
            !_showingUpgrade &&
            (store.isPremium || store.aiTurnsRemaining > 0);
        final isDarkAiTab = isAiUnlockedTab && !isWf;
        final hideBottomNav = isAiUnlockedTab || _showingUpgrade;
        final needsPrivacyConsent =
            store.isAuthenticated && !store.profile.privacyConsentAccepted;

        final screens = [
          HomeScreen(
            store: store,
            onStartExercise: _openExerciseInAiPose,
            onOpenUpgrade: _openUpgradeScreen,
            onOpenNutrition: () => _switchTab(2),
            onOpenRewards: () => _switchTab(3),
          ),
          AiPoseScreen(
            store: store,
            isActive: _currentIndex == 1 && !_showingUpgrade,
            onClose: () => _switchTab(0),
            onOpenUpgrade: _openUpgradeScreen,
          ),
          NutritionScreen(
            store: store,
            onOpenUpgrade: _openUpgradeScreen,
          ),
          RewardHubScreen(store: store),
          AccountScreen(
            store: store,
            onOpenUpgrade: _openUpgradeScreen,
          ),
        ];

        final viewportWidth = MediaQuery.sizeOf(context).width;
        final isWideDesktop = viewportWidth >= 640;

        final appScaffold = Stack(
          children: [
            Scaffold(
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
                      _CompactMobileTopBar(
                        isWireframe: isWf,
                        onToggleWireframe: _handleToggleWireframe,
                      ),
                    if (!store.apiHealth.online && !isAiUnlockedTab)
                      _OfflineBanner(store: store, isWireframe: isWf),
                    Expanded(
                      child: _showingUpgrade
                          ? UpgradeScreen(
                              store: store,
                              onBack: _closeUpgradeScreen,
                            )
                          : IndexedStack(
                              index: _currentIndex,
                              children: screens,
                            ),
                    ),
                  ],
                ),
              ),
              bottomNavigationBar: hideBottomNav
                  ? null
                  : _FitGoBottomNav(
                      currentIndex: _currentIndex,
                      isWireframe: isWf,
                      onTap: _switchTab,
                    ),
            ),

            // First-run Privacy & Medical Consent Overlay Modal
            if (needsPrivacyConsent)
              _PrivacyConsentOverlay(
                isWireframe: isWf,
                onAccept: () async {
                  await store.acceptPrivacyConsentRemote();
                },
              ),
          ],
        );

        if (!isWideDesktop) {
          return appScaffold;
        }

        // Responsive Desktop Presentation Shell (390px wide, adapts cleanly to laptop heights)
        return Scaffold(
          backgroundColor: WireframeColors.canvas,
          body: SafeArea(
            child: Column(
              children: [
                _DesktopTopBar(
                  store: store,
                  onToggleWireframe: _handleToggleWireframe,
                  onResetQa: store.isQaMode ? _handleResetDemoQaOnly : null,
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

class _PrivacyConsentOverlay extends StatelessWidget {
  const _PrivacyConsentOverlay({
    required this.isWireframe,
    required this.onAccept,
  });

  final bool isWireframe;
  final Future<void> Function() onAccept;

  @override
  Widget build(BuildContext context) {
    final wf = WireframeStyle(isWireframe);
    return Positioned.fill(
      child: Container(
        color: const Color(0xCC0F172A),
        padding: const EdgeInsets.all(20),
        alignment: Alignment.center,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: isWireframe
                    ? WireframeColors.dashedBorder
                    : FitGoColors.slateBorder,
                width: isWireframe ? 1.5 : 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: wf.softSurface(FitGoColors.emeraldSoft),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        Icons.shield_outlined,
                        color: wf.ink(FitGoColors.emeraldDark),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Quyền riêng tư & Miễn trừ Y khoa',
                        style: TextStyle(
                          fontFamily: wf.headingFont,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: wf.ink(FitGoColors.navyFit),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const _ConsentBullet(
                  text:
                      'Cam kết bảo mật dữ liệu cá nhân: hồ sơ cơ thể, lịch sử tập và thông tin thanh toán không chia sẻ cho bên thứ ba.',
                ),
                const SizedBox(height: 6),
                const _ConsentBullet(
                  text:
                      'Edge AI 100% trên thiết bị: hình ảnh camera được xử lý cục bộ bởi MediaPipe Pose, tuyệt đối không tải video lên máy chủ.',
                ),
                const SizedBox(height: 6),
                const _ConsentBullet(
                  text:
                      'Miễn trừ y khoa: FitGo AI là trợ lý hỗ trợ kỹ thuật tập luyện, không thay thế bác sĩ hoặc huấn luyện viên chuyên môn.',
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 42,
                  child: ElevatedButton(
                    onPressed: onAccept,
                    style: wf.primaryButtonStyle(
                      highFiBg: FitGoColors.emeraldFit,
                    ),
                    child: const Text('Tôi đã hiểu, tiếp tục'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ConsentBullet extends StatelessWidget {
  const _ConsentBullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 3),
          child: Icon(
            Icons.check_circle_outline_rounded,
            size: 14,
            color: FitGoColors.emeraldDark,
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.4,
              color: FitGoColors.slateText,
            ),
          ),
        ),
      ],
    );
  }
}

class _CompactMobileTopBar extends StatelessWidget {
  const _CompactMobileTopBar({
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
          Row(
            children: [
              FitGoLogoMark(size: 26, wireframe: isWireframe),
              const SizedBox(width: 7),
              FitGoBrandWordmark(fontSize: 14, wireframe: isWireframe),
            ],
          ),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onToggleWireframe,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: isWireframe ? Colors.white : const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isWireframe
                      ? WireframeColors.dashedBorder
                      : const Color(0xFF475569),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.layers_outlined,
                    size: 13,
                    color: isWireframe
                        ? WireframeColors.ink
                        : FitGoColors.orangeFit,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    isWireframe ? 'Low-Fi' : 'High-Fi',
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
      color: wf.softSurface(FitGoColors.orangeSoft),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          Icon(
            Icons.cloud_off_outlined,
            size: 15,
            color: wf.accent(FitGoColors.orangeFit),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Không kết nối được Backend (:4000)',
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
              minimumSize: const Size(0, 24),
            ),
            child: Text(
              'Thử lại',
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

class _DesktopTopBar extends StatelessWidget {
  const _DesktopTopBar({
    required this.store,
    required this.onToggleWireframe,
    this.onResetQa,
  });

  final FitGoStateStore store;
  final VoidCallback onToggleWireframe;
  final VoidCallback? onResetQa;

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
              // Brand Block (FitGo vector mark, zero white box)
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
                              'Mobile App',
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

              // Clean Production Action Bar (no Demo Free / Demo Premium buttons)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Semantics(
                    button: true,
                    toggled: isWf,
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
                                  ? 'API Kết nối'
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

                  // Open Web Portal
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
                        label: const Text(
                          'Mở Web Portal',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Account Button
                  SizedBox(
                    height: 36,
                    child: OutlinedButton.icon(
                      onPressed: () => showFitGoAuthDialog(context, store),
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                            isWf ? WireframeColors.ink : Colors.white,
                        backgroundColor:
                            isWf ? Colors.white : const Color(0xFF1E293B),
                        side: BorderSide(
                          color: isWf
                              ? WireframeColors.dashedBorder
                              : const Color(0xFF334155),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: Icon(
                        store.isAuthenticated
                            ? Icons.person_outline_rounded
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

                  // QA-only Reset button (only visible with ?qa=1)
                  if (onResetQa != null)
                    SizedBox(
                      height: 36,
                      child: OutlinedButton.icon(
                        onPressed: store.isResettingDemo ? null : onResetQa,
                        style: OutlinedButton.styleFrom(
                          foregroundColor:
                              isWf ? WireframeColors.ink : Colors.white,
                          backgroundColor:
                              isWf ? Colors.white : const Color(0xFF1E293B),
                          side: const BorderSide(color: Color(0xFF475569)),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(
                          Icons.restart_alt,
                          size: 15,
                          color: FitGoColors.orangeFit,
                        ),
                        label: const Text(
                          'QA Reset',
                          style: TextStyle(fontSize: 11.5),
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
          height: 60,
          child: Row(
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                label: 'Home',
                selected: currentIndex == 0,
                isWireframe: isWireframe,
                onTap: () => onTap(0),
              ),
              _NavItem(
                icon: Icons.accessibility_new_rounded,
                label: 'AI Pose',
                selected: currentIndex == 1,
                isWireframe: isWireframe,
                onTap: () => onTap(1),
              ),
              _NavItem(
                icon: Icons.restaurant_rounded,
                label: 'Dinh dưỡng',
                selected: currentIndex == 2,
                isWireframe: isWireframe,
                onTap: () => onTap(2),
              ),
              _NavItem(
                icon: Icons.card_giftcard_rounded,
                label: 'Đổi quà',
                selected: currentIndex == 3,
                isWireframe: isWireframe,
                onTap: () => onTap(3),
              ),
              _NavItem(
                icon: Icons.person_rounded,
                label: 'Tài khoản',
                selected: currentIndex == 4,
                isWireframe: isWireframe,
                onTap: () => onTap(4),
              ),
            ],
          ),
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
    final activeColor =
        isWireframe ? WireframeColors.ink : FitGoColors.emeraldFit;
    final inactiveColor =
        isWireframe ? WireframeColors.inkMuted : const Color(0xFF94A3B8);
    final color = selected ? activeColor : inactiveColor;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 21, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhoneStatusBar extends StatelessWidget {
  const _PhoneStatusBar({
    required this.isDark,
    required this.isWireframe,
  });

  final bool isDark;
  final bool isWireframe;

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? FitGoColors.navyFit : FitGoColors.slateBg;
    final fg = isDark ? Colors.white : FitGoColors.navyFit;

    return Container(
      color: bg,
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '09:41',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          // Hardware Dynamic Island remains dark realistic bezel in both High-Fi and Low-Fi
          Container(
            width: 86,
            height: 22,
            decoration: BoxDecoration(
              color: FitGoColors.navyFit,
              borderRadius: BorderRadius.circular(999),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10),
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
            children: [
              Icon(Icons.wifi_rounded, size: 14, color: fg),
              const SizedBox(width: 4),
              Icon(Icons.battery_full_rounded, size: 15, color: fg),
            ],
          ),
        ],
      ),
    );
  }
}
