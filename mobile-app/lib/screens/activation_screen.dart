import 'package:material_ui/material_ui.dart';
import '../models/fitgo_models.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';
import '../widgets/auth_modal.dart';
import '../widgets/wireframe_primitives.dart';

class ActivationScreen extends StatefulWidget {
  const ActivationScreen({
    super.key,
    required this.store,
    required this.onNavigateTab,
  });

  final FitGoStateStore store;
  final ValueChanged<int> onNavigateTab;

  @override
  State<ActivationScreen> createState() => _ActivationScreenState();
}

class _ActivationScreenState extends State<ActivationScreen> {
  final TextEditingController _codeController = TextEditingController();
  String? _selectedPlanId;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  B2cPlanOption get _activePlan {
    final plans = widget.store.b2cPlans;
    if (_selectedPlanId != null) {
      final match = plans.where((p) => p.id == _selectedPlanId);
      if (match.isNotEmpty) return match.first;
    }
    return plans.first;
  }

  Future<void> _activateGymCode() async {
    if (widget.store.isActivatingCode) return;

    final res = await widget.store.activateGymCodeRemote(_codeController.text);
    if (!mounted) return;
    final wf = WireframeStyle(widget.store.isWireframeMode);

    if (!res.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        wf.snackBar(
          res.errorMessage ?? 'Không thể kích hoạt mã phòng gym.',
          highFiBg: FitGoColors.orangeFit,
        ),
      );
      if (res.statusCode == 401) {
        await showFitGoAuthDialog(context, widget.store);
      }
      return;
    }

    final bonus = (res.data?['welcomeBonusFitPoints'] as num?)?.toInt() ?? 100;
    final gymName =
        ((res.data?['gymPartner'] as Map<String, dynamic>?)?['name'] as String?) ??
            widget.store.membership.partnerGymName ??
            'FitGym Q.10';

    ScaffoldMessenger.of(context).showSnackBar(
      wf.snackBar(
        'Mở khóa FitGo Premium B2B2C tại $gymName (+$bonus FitPoints chào mừng)!',
        highFiBg: FitGoColors.emeraldFit,
      ),
    );
  }

  Future<void> _simulateQrScan() async {
    if (_codeController.text.trim().isEmpty) {
      _codeController.text = 'FITGOGYM26';
    }
    await _activateGymCode();
  }

  Future<void> _openB2cCheckoutModal(B2cPlanOption plan) async {
    String selectedProvider = 'MOMO';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => ListenableBuilder(
          listenable: widget.store,
          builder: (ctx, _) {
            final busy = widget.store.isCheckingOutB2c;
            final wf = WireframeStyle(widget.store.isWireframeMode);
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: wf.enabled
                    ? const BorderSide(
                        color: WireframeColors.dashedBorder,
                        width: 1.5,
                      )
                    : BorderSide.none,
              ),
              title: Text(
                'Thanh toán Gói Cá nhân (B2C)',
                style: TextStyle(
                  fontFamily: wf.headingFont,
                  fontFamilyFallback: wf.fallback,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: wf.ink(FitGoColors.navyFit),
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WireframeDashedBox(
                      enabled: wf.enabled,
                      borderRadius: 12,
                      padding: const EdgeInsets.all(10),
                      highFiDecoration: BoxDecoration(
                        color: FitGoColors.orangeSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 16,
                            color: wf.accent(FitGoColors.orangeFit),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Cổng thanh toán giả lập phục vụ Demo MVP (không trừ tiền thật).',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: wf.ink(FitGoColors.navyFit),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plan.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: wf.ink(FitGoColors.navyFit),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${plan.priceText}${plan.periodText} (${plan.durationDays} ngày)',
                            style: TextStyle(
                              fontFamily: wf.headingFont,
                              fontFamilyFallback: wf.fallback,
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                              color: wf.accent(FitGoColors.orangeFit),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Chọn cổng thanh toán:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: wf.ink(FitGoColors.navyFit),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final p in ['MOMO', 'ZALOPAY', 'VNPAY'])
                          ChoiceChip(
                            label: Text(
                              p == 'MOMO'
                                  ? 'MoMo'
                                  : p == 'ZALOPAY'
                                      ? 'ZaloPay'
                                      : 'VNPAY',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            selected: selectedProvider == p,
                            onSelected: busy
                                ? null
                                : (_) =>
                                    setModalState(() => selectedProvider = p),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: busy ? null : () => Navigator.of(ctx).pop(),
                  child: const Text('Hủy'),
                ),
                ElevatedButton(
                  onPressed: busy
                      ? null
                      : () async {
                          final res = await widget.store.checkoutB2cRemote(
                            plan,
                            selectedProvider,
                          );
                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop();
                          if (!mounted) return;
                          if (!res.success || res.data == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              wf.snackBar(
                                res.errorMessage ?? 'Thanh toán thất bại.',
                                highFiBg: FitGoColors.orangeFit,
                              ),
                            );
                            if (res.statusCode == 401 && mounted) {
                              await showFitGoAuthDialog(context, widget.store);
                            }
                            return;
                          }
                          await _showB2cReceiptDialog(plan, res.data!);
                        },
                  style: wf.primaryButtonStyle(highFiBg: FitGoColors.orangeFit),
                  child: Text(busy ? 'Đang xử lý…' : 'Xác nhận thanh toán'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _showB2cReceiptDialog(
    B2cPlanOption plan,
    B2cOrderReceipt receipt,
  ) async {
    final wf = WireframeStyle(widget.store.isWireframeMode);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: wf.enabled
              ? const BorderSide(color: WireframeColors.dashedBorder, width: 1.5)
              : BorderSide.none,
        ),
        title: Row(
          children: [
            Icon(Icons.check_circle, color: wf.accent(FitGoColors.emeraldFit)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Kích hoạt Premium B2C Thành công',
                style: TextStyle(
                  fontFamily: wf.headingFont,
                  fontFamilyFallback: wf.fallback,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: wf.ink(FitGoColors.navyFit),
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Mã đơn: ${receipt.orderCode}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
            ),
            const SizedBox(height: 4),
            Text(
              'Gói: ${plan.name} (${plan.priceText}${plan.periodText})',
              style: const TextStyle(fontSize: 12),
            ),
            Text(
              'Cổng thanh toán: ${receipt.paymentProvider}',
              style: const TextStyle(fontSize: 12),
            ),
            Text(
              'Thời hạn mở khóa: ${receipt.durationDays} ngày',
              style: const TextStyle(fontSize: 12),
            ),
            if (receipt.expiresAtLabel != null)
              Text(
                'Hiệu lực tới: ${receipt.expiresAtLabel}',
                style: const TextStyle(fontSize: 12),
              ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: wf.primaryButtonStyle(highFiBg: FitGoColors.emeraldFit),
            child: const Text('Hoàn tất'),
          ),
        ],
      ),
    );
  }

  void _showMedicalDisclaimerDialog() {
    final wf = WireframeStyle(widget.store.isWireframeMode);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: wf.enabled
              ? const BorderSide(color: WireframeColors.dashedBorder, width: 1.5)
              : BorderSide.none,
        ),
        title: Row(
          children: [
            Icon(
              Icons.health_and_safety,
              color: wf.accent(FitGoColors.emeraldFit),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Miễn trừ Y khoa & Quyền riêng tư AI',
                style: TextStyle(
                  fontFamily: wf.headingFont,
                  fontFamilyFallback: wf.fallback,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: wf.ink(FitGoColors.navyFit),
                ),
              ),
            ),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '1. Miễn trừ Trách nhiệm Y khoa:',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
              SizedBox(height: 4),
              Text(
                'FitGo là trợ lý AI hỗ trợ tập luyện dựa trên khuyến nghị công khai của ACSM. Ứng dụng không thay thế huấn luyện viên chuyên môn (PT) hay bác sĩ. Hãy dừng tập ngay nếu thấy đau khớp bất thường.',
                style: TextStyle(fontSize: 12, height: 1.45),
              ),
              SizedBox(height: 10),
              Text(
                '2. Cam kết Xử lý Edge AI trên Thiết bị:',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
              SizedBox(height: 4),
              Text(
                'Khung hình camera MediaPipe/ML Kit được xử lý 100% cục bộ trên điện thoại của bạn, tuyệt đối không tải video lên máy chủ; tuân thủ Luật BVDLCN 91/2025/QH15 & NĐ 356/2025/NĐ-CP.',
                style: TextStyle(fontSize: 12, height: 1.45),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () async {
              await widget.store.acceptMedicalDisclaimerRemote();
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                wf.snackBar(
                  'Đã xác nhận đồng ý Miễn trừ Y khoa & Quyền riêng tư AI.',
                  highFiBg: FitGoColors.emeraldFit,
                ),
              );
            },
            style: wf.primaryButtonStyle(highFiBg: FitGoColors.emeraldFit),
            child: const Text('Tôi đã hiểu & Đồng ý'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final membership = widget.store.membership;
    final selectedPlan = _activePlan;
    final wf = WireframeStyle(widget.store.isWireframeMode);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Hero card + Account switcher
        WireframeDashedBox(
          enabled: wf.enabled,
          borderRadius: 24,
          strokeWidth: 1.8,
          clipBehavior: Clip.antiAlias,
          highFiDecoration: BoxDecoration(
            color: FitGoColors.navyFit,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Stack(
            children: [
              if (!wf.enabled)
                Positioned(
                  right: -24,
                  bottom: -24,
                  child: Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: FitGoColors.emeraldFit.withValues(alpha: 0.16),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: WireframeDashedBox(
                            enabled: wf.enabled,
                            borderRadius: 20,
                            backgroundColor: Colors.white,
                            strokeWidth: 1.2,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            highFiDecoration: BoxDecoration(
                              color:
                                  FitGoColors.emeraldFit.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.auto_awesome,
                                  size: 13,
                                  color: wf.accent(FitGoColors.emeraldFit),
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    widget.store.isAuthenticated
                                        ? '${widget.store.profile.fullName} • ${widget.store.profile.email}'
                                        : 'Chưa đăng nhập • Chế độ khách',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: wf.ink(const Color(0xFF34D399)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        WireframeDashedBox(
                          enabled: wf.enabled,
                          borderRadius: 10,
                          backgroundColor: Colors.white,
                          strokeWidth: 1.3,
                          child: TextButton(
                            onPressed: () =>
                                showFitGoAuthDialog(context, widget.store),
                            style: TextButton.styleFrom(
                              foregroundColor:
                                  wf.enabled ? WireframeColors.ink : Colors.white,
                              backgroundColor: wf.enabled
                                  ? Colors.transparent
                                  : const Color(0xFF1E293B),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              minimumSize: const Size(0, 28),
                            ),
                            child: Text(
                              widget.store.isAuthenticated
                                  ? 'Tài khoản'
                                  : 'Đăng nhập',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Kích hoạt đặc quyền Hội viên FitGo',
                      style: TextStyle(
                        fontFamily: wf.headingFont,
                        fontFamilyFallback: wf.fallback,
                        fontWeight: FontWeight.w800,
                        fontSize: 17.5,
                        color: wf.ink(Colors.white),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tập có kỷ luật – Nhận quà mỗi ngày. Liên kết phòng gym đối tác (B2B2C) hoặc chọn gói cá nhân (B2C).',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: wf.muted(const Color(0xFFCBD5E1)),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Current Membership & Unlocked Benefits
        Container(
          padding: const EdgeInsets.all(14),
          decoration: wf.cardDecoration(
            highFiBorder: membership.isPremium
                ? FitGoColors.emeraldFit
                : FitGoColors.slateBorder,
            highFiBorderWidth: membership.isPremium ? 1.5 : 1,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'TRẠNG THÁI GÓI HIỆN TẠI',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: wf.muted(FitGoColors.slateMuted),
                    ),
                  ),
                  WireframeDashedBox(
                    enabled: wf.enabled,
                    borderRadius: 20,
                    strokeWidth: 1.2,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    highFiDecoration: BoxDecoration(
                      color: membership.isPremium
                          ? FitGoColors.emeraldSoft
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      membership.badgeText,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: wf.ink(
                          membership.isPremium
                              ? FitGoColors.emeraldDark
                              : FitGoColors.slateText,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                membership.title,
                style: TextStyle(
                  fontFamily: wf.headingFont,
                  fontFamilyFallback: wf.fallback,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: wf.ink(FitGoColors.navyFit),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                membership.description,
                style: TextStyle(
                  fontSize: 12,
                  color: wf.muted(FitGoColors.slateMuted),
                ),
              ),
              const SizedBox(height: 8),
              const Divider(height: 12, color: FitGoColors.slateBorder),
              Text(
                'Quyền lợi đang mở khóa:',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: wf.ink(FitGoColors.navyFit),
                ),
              ),
              const SizedBox(height: 6),
              ...membership.unlockedBenefits.map(
                (b) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle,
                        size: 15,
                        color: wf.accent(FitGoColors.emeraldFit),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          b,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: wf.ink(FitGoColors.slateText),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (membership.isPremium) ...[
                const SizedBox(height: 10),
                WireframeDashedBox(
                  enabled: wf.enabled,
                  borderRadius: 12,
                  strokeWidth: 1.5,
                  child: SizedBox(
                    width: double.infinity,
                    height: 40,
                    child: TextButton.icon(
                      onPressed: () => widget.onNavigateTab(1),
                      style: TextButton.styleFrom(
                        backgroundColor: wf.enabled
                            ? Colors.transparent
                            : FitGoColors.emeraldSoft,
                        foregroundColor: wf.ink(FitGoColors.emeraldDark),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: wf.enabled
                              ? BorderSide.none
                              : BorderSide(
                                  color: FitGoColors.emeraldFit
                                      .withValues(alpha: 0.4),
                                ),
                        ),
                      ),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                      label: Text(
                        'Đi tới Lộ trình tập hôm nay',
                        style: TextStyle(
                          fontFamily: wf.headingFont,
                          fontFamilyFallback: wf.fallback,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // BLOCK A: B2B2C GYM SPONSOR CODE
        Container(
          padding: const EdgeInsets.all(14),
          decoration: wf.cardDecoration(
            highFiBorder: FitGoColors.emeraldFit.withValues(alpha: 0.5),
            highFiBorderWidth: 1.5,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  WireframeDashedBox(
                    enabled: wf.enabled,
                    borderRadius: 10,
                    strokeWidth: 1.3,
                    padding: const EdgeInsets.all(8),
                    highFiDecoration: BoxDecoration(
                      color: FitGoColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.qr_code_2,
                      color: wf.accent(FitGoColors.emeraldFit),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mã đối tác Phòng Gym (B2B2C)',
                          style: TextStyle(
                            fontFamily: wf.headingFont,
                            fontFamilyFallback: wf.fallback,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: wf.ink(FitGoColors.navyFit),
                          ),
                        ),
                        Text(
                          'Mở khóa FitGo Premium B2B2C (0đ) & nhận +100 FitPoints',
                          style: TextStyle(
                            fontSize: 11,
                            color: wf.muted(FitGoColors.emeraldDark),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  Text(
                    'Mã thử nghiệm:',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: wf.muted(FitGoColors.slateMuted),
                    ),
                  ),
                  ActionChip(
                    label: Text(
                      'FITGOGYM26',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        color: wf.ink(FitGoColors.orangeFit),
                      ),
                    ),
                    backgroundColor: wf.softSurface(FitGoColors.orangeSoft),
                    side: wf.enabled
                        ? const BorderSide(color: WireframeColors.dashedBorder)
                        : BorderSide.none,
                    padding: EdgeInsets.zero,
                    onPressed: () {
                      _codeController.text = 'FITGOGYM26';
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 42,
                      child: TextField(
                        controller: _codeController,
                        textCapitalization: TextCapitalization.characters,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          color: FitGoColors.navyFit,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Nhập mã (VD: FITGOGYM26)…',
                          hintStyle: TextStyle(
                            fontFamily: wf.bodyFont,
                            fontFamilyFallback: wf.fallback,
                            fontWeight: FontWeight.w400,
                            fontSize: 11.5,
                            color: wf.muted(const Color(0xFF94A3B8)),
                          ),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  WireframeDashedBox(
                    enabled: wf.enabled,
                    borderRadius: 12,
                    strokeWidth: 1.5,
                    child: SizedBox(
                      height: 42,
                      child: ElevatedButton(
                        onPressed: widget.store.isActivatingCode
                            ? null
                            : _activateGymCode,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: wf.enabled
                              ? Colors.transparent
                              : FitGoColors.emeraldFit,
                          foregroundColor:
                              wf.enabled ? WireframeColors.ink : Colors.white,
                          elevation: 0,
                          shadowColor: Colors.transparent,
                          side: BorderSide.none,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          widget.store.isActivatingCode
                              ? 'Đang kiểm tra…'
                              : 'Kích hoạt',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 38,
                child: TextButton.icon(
                  onPressed:
                      widget.store.isActivatingCode ? null : _simulateQrScan,
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFF1F5F9),
                    foregroundColor: FitGoColors.navyFit,
                    side: wf.enabled
                        ? const BorderSide(color: WireframeColors.cardBorder)
                        : BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(
                    Icons.qr_code_scanner,
                    size: 16,
                    color: wf.accent(FitGoColors.emeraldFit),
                  ),
                  label: const Text(
                    'Quét QR tại quầy Gym (Mô phỏng Demo)',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // BLOCK B: B2C DIRECT PERSONAL SUBSCRIPTION (79k / 199k / 599k)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: wf.cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  WireframeDashedBox(
                    enabled: wf.enabled,
                    borderRadius: 20,
                    strokeWidth: 1.2,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    highFiDecoration: BoxDecoration(
                      color: FitGoColors.orangeSoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Gói B2C Trực tiếp',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: wf.ink(FitGoColors.orangeFit),
                      ),
                    ),
                  ),
                  Text(
                    'MoMo / ZaloPay / VNPAY',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: wf.muted(FitGoColors.slateMuted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Chọn gói FitGo Premium Cá nhân',
                style: TextStyle(
                  fontFamily: wf.headingFont,
                  fontFamilyFallback: wf.fallback,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: wf.ink(FitGoColors.navyFit),
                ),
              ),
              const SizedBox(height: 8),
              ...widget.store.b2cPlans.map((plan) {
                final selected = selectedPlan.id == plan.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _selectedPlanId = plan.id),
                    child: WireframeDashedBox(
                      enabled: wf.enabled && selected,
                      borderRadius: 12,
                      strokeWidth: 1.5,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      highFiDecoration: BoxDecoration(
                        color: selected
                            ? wf.softSurface(FitGoColors.orangeSoft)
                            : FitGoColors.slateBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? wf.ink(FitGoColors.orangeFit)
                              : wf.border(FitGoColors.slateBorder),
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            selected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            size: 18,
                            color: selected
                                ? wf.accent(FitGoColors.orangeFit)
                                : wf.muted(FitGoColors.slateMuted),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  plan.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                    color: wf.ink(FitGoColors.navyFit),
                                  ),
                                ),
                                Text(
                                  plan.highlightNote,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: wf.muted(FitGoColors.slateMuted),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${plan.priceText}${plan.periodText}',
                            style: TextStyle(
                              fontFamily: wf.headingFont,
                              fontFamilyFallback: wf.fallback,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                              color: wf.ink(FitGoColors.navyFit),
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 4),
              WireframeDashedBox(
                enabled: wf.enabled,
                borderRadius: 12,
                strokeWidth: 1.5,
                child: SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: widget.store.isCheckingOutB2c
                        ? null
                        : () => _openB2cCheckoutModal(selectedPlan),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: wf.enabled
                          ? Colors.transparent
                          : FitGoColors.orangeFit,
                      foregroundColor:
                          wf.enabled ? WireframeColors.ink : Colors.white,
                      elevation: 0,
                      shadowColor: Colors.transparent,
                      side: BorderSide.none,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Đăng ký ${selectedPlan.priceText}${selectedPlan.periodText}',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Compact 1-Row Legal & Medical Disclaimer Card (tap to view full modal)
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _showMedicalDisclaimerDialog,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: wf.enabled
                    ? WireframeColors.dashedBorder
                    : FitGoColors.slateBorder,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.privacy_tip_outlined,
                  size: 18,
                  color: wf.ink(FitGoColors.navyFit),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Miễn trừ Y khoa & Cam kết Edge AI',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: wf.ink(FitGoColors.navyFit),
                        ),
                      ),
                      Text(
                        'AI hỗ trợ theo ACSM • Video 100% cục bộ (Luật 91/2025)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: wf.muted(FitGoColors.slateMuted),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                if (widget.store.medicalDisclaimerAccepted)
                  WireframeDashedBox(
                    enabled: wf.enabled,
                    borderRadius: 8,
                    backgroundColor: Colors.white,
                    strokeWidth: 1.2,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    highFiDecoration: BoxDecoration(
                      color: FitGoColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Đã đồng ý',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: wf.ink(FitGoColors.emeraldDark),
                      ),
                    ),
                  ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: wf.muted(FitGoColors.slateMuted),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
