import 'package:material_ui/material_ui.dart';
import '../models/fitgo_models.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';
import '../widgets/auth_modal.dart';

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

    if (!res.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.errorMessage ?? 'Không thể kích hoạt mã phòng gym.'),
          backgroundColor: FitGoColors.orangeFit,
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
      SnackBar(
        content: Text(
          'Mở khóa FitGo Premium B2B2C tại $gymName (+$bonus FitPoints chào mừng)!',
        ),
        backgroundColor: FitGoColors.emeraldFit,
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
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: const Text(
                'Thanh toán Gói Cá nhân (B2C)',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontWeight: FontWeight.w800,
                  fontSize: 15.5,
                  color: FitGoColors.navyFit,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: FitGoColors.orangeSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 16,
                            color: FitGoColors.orangeFit,
                          ),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Cổng thanh toán giả lập phục vụ Demo MVP (không trừ tiền thật).',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: FitGoColors.navyFit,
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
                        border: Border.all(color: FitGoColors.slateBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plan.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: FitGoColors.navyFit,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${plan.priceText}${plan.periodText} (${plan.durationDays} ngày)',
                            style: const TextStyle(
                              fontFamily: 'Montserrat',
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: FitGoColors.orangeFit,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Chọn cổng thanh toán:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: FitGoColors.navyFit,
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
                                : (_) => setModalState(() => selectedProvider = p),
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
                              SnackBar(
                                content: Text(
                                  res.errorMessage ?? 'Thanh toán thất bại.',
                                ),
                                backgroundColor: FitGoColors.orangeFit,
                              ),
                            );
                            if (res.statusCode == 401 && mounted) {
                              await showFitGoAuthDialog(context, widget.store);
                            }
                            return;
                          }
                          await _showB2cReceiptDialog(plan, res.data!);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: FitGoColors.orangeFit,
                  ),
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
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: FitGoColors.emeraldFit),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Kích hoạt Premium B2C Thành công',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: FitGoColors.navyFit,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mã đơn: ${receipt.orderCode}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
            const SizedBox(height: 4),
            Text('Gói: ${plan.name} (${plan.priceText}${plan.periodText})', style: const TextStyle(fontSize: 12)),
            Text('Cổng thanh toán: ${receipt.paymentProvider}', style: const TextStyle(fontSize: 12)),
            Text('Thời hạn mở khóa: ${receipt.durationDays} ngày', style: const TextStyle(fontSize: 12)),
            if (receipt.expiresAtLabel != null)
              Text('Hiệu lực tới: ${receipt.expiresAtLabel}', style: const TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hoàn tất'),
          ),
        ],
      ),
    );
  }

  void _showMedicalDisclaimerDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.health_and_safety, color: FitGoColors.emeraldFit),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Miễn trừ Y khoa & Quyền riêng tư AI',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: FitGoColors.navyFit,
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
                const SnackBar(
                  content: Text('Đã xác nhận đồng ý Miễn trừ Y khoa & Quyền riêng tư AI.'),
                  backgroundColor: FitGoColors.emeraldFit,
                ),
              );
            },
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

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Hero card + Account switcher
        Container(
          decoration: BoxDecoration(
            color: FitGoColors.navyFit,
            borderRadius: BorderRadius.circular(24),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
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
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  FitGoColors.emeraldFit.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.auto_awesome,
                                  size: 13,
                                  color: FitGoColors.emeraldFit,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    widget.store.isAuthenticated
                                        ? '${widget.store.profile.fullName} • ${widget.store.profile.email}'
                                        : 'Chưa đăng nhập • Chế độ khách',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF34D399),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () =>
                              showFitGoAuthDialog(context, widget.store),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: const Color(0xFF1E293B),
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
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Kích hoạt đặc quyền Hội viên FitGo',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Tập có kỷ luật – Nhận quà mỗi ngày. Liên kết phòng gym đối tác (B2B2C) hoặc chọn gói cá nhân (B2C).',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFFCBD5E1),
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
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: FitGoColors.cardShadow,
            border: Border.all(
              color: membership.isPremium
                  ? FitGoColors.emeraldFit
                  : FitGoColors.slateBorder,
              width: membership.isPremium ? 1.5 : 1,
            ),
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
                  const Text(
                    'TRẠNG THÁI GÓI HIỆN TẠI',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: FitGoColors.slateMuted,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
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
                        color: membership.isPremium
                            ? FitGoColors.emeraldDark
                            : FitGoColors.slateText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                membership.title,
                style: const TextStyle(
                  fontFamily: 'Montserrat',
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: FitGoColors.navyFit,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                membership.description,
                style: const TextStyle(
                  fontSize: 12,
                  color: FitGoColors.slateMuted,
                ),
              ),
              const SizedBox(height: 8),
              const Divider(height: 12, color: FitGoColors.slateBorder),
              const Text(
                'Quyền lợi đang mở khóa:',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: FitGoColors.navyFit,
                ),
              ),
              const SizedBox(height: 6),
              ...membership.unlockedBenefits.map(
                (b) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        size: 15,
                        color: FitGoColors.emeraldFit,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          b,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: FitGoColors.slateText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (membership.isPremium) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 40,
                  child: TextButton.icon(
                    onPressed: () => widget.onNavigateTab(1),
                    style: TextButton.styleFrom(
                      backgroundColor: FitGoColors.emeraldSoft,
                      foregroundColor: FitGoColors.emeraldDark,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: FitGoColors.emeraldFit.withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                    label: const Text(
                      'Đi tới Lộ trình tập hôm nay',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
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
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: FitGoColors.cardShadow,
            border: Border.all(
              color: FitGoColors.emeraldFit.withValues(alpha: 0.5),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: FitGoColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.qr_code_2,
                      color: FitGoColors.emeraldFit,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mã đối tác Phòng Gym (B2B2C)',
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: FitGoColors.navyFit,
                          ),
                        ),
                        Text(
                          'Mở khóa FitGo Premium B2B2C (0đ) & nhận +100 FitPoints',
                          style: TextStyle(
                            fontSize: 11,
                            color: FitGoColors.emeraldDark,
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
                  const Text(
                    'Mã thử nghiệm:',
                    style: TextStyle(fontSize: 11.5, color: FitGoColors.slateMuted),
                  ),
                  ActionChip(
                    label: const Text(
                      'FITGOGYM26',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        color: FitGoColors.orangeFit,
                      ),
                    ),
                    backgroundColor: FitGoColors.orangeSoft,
                    side: BorderSide.none,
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
                          hintStyle: const TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w400,
                            fontSize: 12,
                            color: Color(0xFF94A3B8),
                          ),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: FitGoColors.slateInputBorder,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: FitGoColors.emeraldFit,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 42,
                    child: ElevatedButton(
                      onPressed: widget.store.isActivatingCode
                          ? null
                          : _activateGymCode,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: FitGoColors.emeraldFit,
                        foregroundColor: Colors.white,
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
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(
                    Icons.qr_code_scanner,
                    size: 16,
                    color: FitGoColors.emeraldFit,
                  ),
                  label: const Text(
                    'Quét QR tại quầy Gym (Mô phỏng Demo)',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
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
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: FitGoColors.cardShadow,
            border: Border.all(color: FitGoColors.slateBorder),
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
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: FitGoColors.orangeSoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Gói B2C Trực tiếp',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: FitGoColors.orangeFit,
                      ),
                    ),
                  ),
                  const Text(
                    'MoMo / ZaloPay / VNPAY',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: FitGoColors.slateMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Chọn gói FitGo Premium Cá nhân',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: FitGoColors.navyFit,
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
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? FitGoColors.orangeSoft
                            : FitGoColors.slateBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? FitGoColors.orangeFit
                              : FitGoColors.slateBorder,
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
                                ? FitGoColors.orangeFit
                                : FitGoColors.slateMuted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  plan.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                    color: FitGoColors.navyFit,
                                  ),
                                ),
                                Text(
                                  plan.highlightNote,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: FitGoColors.slateMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${plan.priceText}${plan.periodText}',
                            style: const TextStyle(
                              fontFamily: 'Montserrat',
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                              color: FitGoColors.navyFit,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  onPressed: widget.store.isCheckingOutB2c
                      ? null
                      : () => _openB2cCheckoutModal(selectedPlan),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: FitGoColors.orangeFit,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Đăng ký ${selectedPlan.priceText}${selectedPlan.periodText}',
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
              border: Border.all(color: FitGoColors.slateBorder),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.privacy_tip_outlined,
                  size: 18,
                  color: FitGoColors.navyFit,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Miễn trừ Y khoa & Cam kết Edge AI',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: FitGoColors.navyFit,
                        ),
                      ),
                      Text(
                        'AI hỗ trợ theo ACSM • Video 100% cục bộ (Luật 91/2025)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: FitGoColors.slateMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                if (widget.store.medicalDisclaimerAccepted)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: FitGoColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Đã đồng ý',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: FitGoColors.emeraldDark,
                      ),
                    ),
                  ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: FitGoColors.slateMuted,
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
