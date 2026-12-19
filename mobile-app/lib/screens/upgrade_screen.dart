import 'package:material_ui/material_ui.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';
import '../widgets/auth_modal.dart';
import '../widgets/wireframe_primitives.dart';

class UpgradeScreen extends StatefulWidget {
  const UpgradeScreen({
    super.key,
    required this.store,
    required this.onBack,
  });

  final FitGoStateStore store;
  final VoidCallback onBack;

  @override
  State<UpgradeScreen> createState() => _UpgradeScreenState();
}

class _UpgradeScreenState extends State<UpgradeScreen> {
  final _gymCodeCtrl = TextEditingController();

  @override
  void dispose() {
    _gymCodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _startBankSubscribeFlow() async {
    final store = widget.store;
    if (!store.isAuthenticated) {
      await showFitGoAuthDialog(context, store);
      if (!mounted || !store.isAuthenticated) return;
    }

    var selectedBank = store.supportedBanks.isNotEmpty
        ? store.supportedBanks.first
        : 'Vietcombank';
    final accountCtrl = TextEditingController();
    var agreed = false;
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final wf = WireframeStyle(store.isWireframeMode);
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              'Liên kết ngân hàng thanh toán',
              style: TextStyle(
                fontFamily: wf.headingFont,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Gói FitGo Premium · 79.000đ/tháng. Hệ thống chỉ lưu tên ngân hàng và 4 số cuối để bảo mật.',
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.4,
                      color: FitGoColors.slateMuted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedBank,
                    decoration: const InputDecoration(
                      labelText: 'Chọn ngân hàng',
                    ),
                    items: store.supportedBanks
                        .map(
                          (bank) => DropdownMenuItem(
                            value: bank,
                            child: Text(bank),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedBank = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: accountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Số tài khoản / Số thẻ (tối thiểu 6 số)',
                      hintText: 'VD: 0123456789',
                    ),
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    value: agreed,
                    onChanged: (v) => setModalState(() => agreed = v ?? false),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text(
                      'Tôi đồng ý tự động gia hạn 79.000đ/tháng và có thể hủy bất kỳ lúc nào trong Tài khoản.',
                      style: TextStyle(fontSize: 11.5, height: 1.35),
                    ),
                  ),
                  if (errorText != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        errorText!,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFFDC2626),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: store.isCheckingOutB2c
                    ? null
                    : () async {
                        final digits = accountCtrl.text.replaceAll(
                          RegExp(r'\D'),
                          '',
                        );
                        if (digits.length < 6) {
                          setModalState(() {
                            errorText =
                                'Vui lòng nhập ít nhất 6 chữ số tài khoản/thẻ.';
                          });
                          return;
                        }
                        if (!agreed) {
                          setModalState(() {
                            errorText =
                                'Vui lòng tick đồng ý điều khoản gia hạn tự động.';
                          });
                          return;
                        }
                        final res = await store.bankSubscribeRemote(
                          bankName: selectedBank,
                          accountNumber: digits,
                          autoRenewConsent: true,
                        );
                        if (!ctx.mounted) return;
                        if (res.success) {
                          Navigator.of(ctx).pop();
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            wf.snackBar(
                              'Chào mừng bạn đến với FitGo Premium! Toàn bộ tính năng đã mở khóa.',
                              highFiBg: FitGoColors.emeraldFit,
                            ),
                          );
                          widget.onBack();
                        } else {
                          setModalState(() {
                            errorText = res.errorMessage ?? 'Thanh toán thất bại.';
                          });
                        }
                      },
                style: wf.primaryButtonStyle(highFiBg: FitGoColors.orangeFit),
                child: Text(
                  store.isCheckingOutB2c
                      ? 'Đang xử lý…'
                      : 'Xác nhận 79.000đ/tháng',
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _handleActivateGymCode() async {
    final wf = WireframeStyle(widget.store.isWireframeMode);
    final res = await widget.store.activateGymCodeRemote(_gymCodeCtrl.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      wf.snackBar(
        res.success
            ? (res.data ?? 'Kích hoạt FitGo Premium B2B2C thành công!')
            : (res.errorMessage ?? 'Mã kích hoạt không hợp lệ.'),
        highFiBg: res.success ? FitGoColors.emeraldFit : FitGoColors.orangeFit,
      ),
    );
    if (res.success) {
      _gymCodeCtrl.clear();
      widget.onBack();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final isWf = store.isWireframeMode;
    final wf = WireframeStyle(isWf);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: widget.onBack,
                icon: Icon(
                  Icons.arrow_back_rounded,
                  size: 20,
                  color: wf.ink(FitGoColors.navyFit),
                ),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  minimumSize: const Size(36, 36),
                  padding: EdgeInsets.zero,
                  side: BorderSide(color: wf.border(FitGoColors.slateBorder)),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Chọn gói của bạn',
                style: TextStyle(
                  fontFamily: wf.headingFont,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: wf.ink(FitGoColors.navyFit),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 2-Column Side-by-Side Comparison Card (Free 0đ vs Premium 79.000đ/tháng)
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: wf.border(FitGoColors.slateBorder),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Free',
                        style: TextStyle(
                          fontFamily: wf.headingFont,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: wf.ink(FitGoColors.navyFit),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '0đ',
                        style: TextStyle(
                          fontFamily: wf.headingFont,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: wf.muted(FitGoColors.slateMuted),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: WireframeDashedBox(
                  enabled: isWf,
                  borderRadius: 16,
                  backgroundColor: WireframeColors.surface,
                  strokeWidth: 1.6,
                  padding: const EdgeInsets.all(12),
                  highFiDecoration: BoxDecoration(
                    color: FitGoColors.navyFit,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: FitGoColors.emeraldFit,
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Premium',
                            style: TextStyle(
                              fontFamily: wf.headingFont,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: isWf ? WireframeColors.ink : Colors.white,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: isWf
                                  ? Colors.white
                                  : FitGoColors.orangeFit,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Đề xuất',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: isWf ? WireframeColors.ink : Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '79.000đ/tháng',
                        style: TextStyle(
                          fontFamily: wf.headingFont,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: isWf
                              ? WireframeColors.ink
                              : FitGoColors.emeraldFit,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 7-Row Feature Matrix
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: wf.border(FitGoColors.slateBorder)),
              boxShadow: isWf ? null : FitGoColors.cardShadow,
            ),
            child: Column(
              children: [
                for (var i = 0; i < store.planComparisonRows.length; i++) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 5,
                          child: Text(
                            store.planComparisonRows[i].feature,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: wf.ink(FitGoColors.slateText),
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            store.planComparisonRows[i].freeValue,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: store.planComparisonRows[i].freeIncluded
                                  ? wf.ink(FitGoColors.slateText)
                                  : wf.muted(const Color(0xFF94A3B8)),
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            store.planComparisonRows[i].premiumValue,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: wf.ink(FitGoColors.emeraldDark),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (i < store.planComparisonRows.length - 1)
                    Divider(
                      height: 1,
                      color: wf.border(FitGoColors.slateBorder),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: store.isPremium ? null : _startBankSubscribeFlow,
              style: wf.primaryButtonStyle(highFiBg: FitGoColors.orangeFit),
              child: Text(
                store.isPremium
                    ? 'Bạn đang sử dụng FitGo Premium'
                    : 'Nâng cấp Premium · 79.000đ/tháng',
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Collapsible B2B2C Gym Partner Code Block (preserves FITGOGYM26 cleanly)
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: wf.border(FitGoColors.slateBorder)),
            ),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 12),
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              shape: const Border(),
              title: Text(
                'Bạn có mã tài trợ từ Phòng Gym đối tác (B2B2C)?',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: wf.ink(FitGoColors.navyFit),
                ),
              ),
              children: [
                Text(
                  'Nhập mã kích hoạt từ quầy lễ tân phòng gym đối tác (ví dụ FITGOGYM26) để nhận FitGo Premium miễn phí.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: wf.muted(FitGoColors.slateMuted),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 42,
                        child: TextField(
                          controller: _gymCodeCtrl,
                          textCapitalization: TextCapitalization.characters,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Nhập mã phòng gym (VD: FITGOGYM26)',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 42,
                      child: ElevatedButton(
                        onPressed: store.isActivatingCode
                            ? null
                            : _handleActivateGymCode,
                        style: wf.primaryButtonStyle(
                          highFiBg: FitGoColors.emeraldFit,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        child: Text(
                          store.isActivatingCode ? 'Đang kích hoạt…' : 'Kích hoạt',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
