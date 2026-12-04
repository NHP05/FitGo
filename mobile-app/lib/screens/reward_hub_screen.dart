import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/fitgo_models.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';
import '../widgets/auth_modal.dart';

class RewardHubScreen extends StatefulWidget {
  const RewardHubScreen({super.key, required this.store});

  final FitGoStateStore store;

  @override
  State<RewardHubScreen> createState() => _RewardHubScreenState();
}

class _RewardHubScreenState extends State<RewardHubScreen> {
  VoucherCategory? _selectedCategory;
  bool _isPreviewLoading = false;

  Future<void> _selectCategory(VoucherCategory? cat) async {
    setState(() => _selectedCategory = cat);
    await widget.store.loadVouchers(category: cat);
  }

  /// Opens Confirmation Dialog with authoritative Before -> After balance from /preview
  Future<void> _openConfirmRedeemDialog(VoucherItem voucher) async {
    if (_isPreviewLoading || widget.store.isRedeemingVoucher) return;

    setState(() => _isPreviewLoading = true);
    final previewRes = await widget.store.previewVoucherRemote(voucher);
    if (!mounted) return;
    setState(() => _isPreviewLoading = false);

    if (!previewRes.success || previewRes.data == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            previewRes.errorMessage ?? 'Không thể kiểm tra số dư đổi quà.',
          ),
          backgroundColor: FitGoColors.orangeFit,
        ),
      );
      if (previewRes.statusCode == 401) {
        await showFitGoAuthDialog(context, widget.store);
      }
      return;
    }

    final preview = previewRes.data!;
    if (!preview.canRedeem) {
      final msg = preview.stock <= 0
          ? 'Ưu đãi ${voucher.brand} hiện đã hết tồn kho.'
          : 'Bạn còn thiếu ${preview.missingPoints} FitPoints để đổi ưu đãi ${voucher.brand}.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: FitGoColors.orangeFit,
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => ListenableBuilder(
        listenable: widget.store,
        builder: (ctx, _) {
          final redeeming = widget.store.isRedeemingVoucher;
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              'Xác nhận đổi E-Voucher',
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: FitGoColors.navyFit,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: FitGoColors.slateBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: FitGoColors.slateBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        preview.partnerName,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: FitGoColors.emeraldDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        preview.title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: FitGoColors.navyFit,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tồn kho còn: ${preview.stock} mã',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: FitGoColors.slateMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: FitGoColors.orangeSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Số dư FitPoints:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: FitGoColors.slateText,
                        ),
                      ),
                      Text(
                        '${formatPoints(preview.balanceBefore)} → ${formatPoints(preview.balanceAfter)} FitPoints',
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: FitGoColors.orangeFit,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: redeeming ? null : () => Navigator.of(ctx).pop(),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: redeeming
                    ? null
                    : () async {
                        final res =
                            await widget.store.redeemVoucherRemote(voucher);
                        if (!ctx.mounted) return;
                        Navigator.of(ctx).pop();
                        if (!mounted) return;
                        if (!res.success || res.data == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                res.errorMessage ?? 'Đổi voucher thất bại.',
                              ),
                              backgroundColor: FitGoColors.orangeFit,
                            ),
                          );
                          return;
                        }
                        if (_selectedCategory != null) {
                          await widget.store.loadVouchers(
                            category: _selectedCategory,
                          );
                        }
                        if (!mounted) return;
                        _openQrVoucherDialog(res.data!);
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: FitGoColors.orangeFit,
                ),
                child: Text(redeeming ? 'Đang đổi…' : 'Xác nhận đổi'),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Reopen ANY redeemed voucher QR from My Vouchers
  void _openQrVoucherDialog(RedeemedVoucher redeemed) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: FitGoColors.emeraldSoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 14,
                    color: FitGoColors.emeraldDark,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Đổi E-Voucher Thành Công (${redeemed.status})',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: FitGoColors.emeraldDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${redeemed.voucher.brand} • ${redeemed.voucher.title}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Montserrat',
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: FitGoColors.navyFit,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: 140,
              height: 140,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: FitGoColors.emeraldFit,
                  width: 2,
                ),
              ),
              child: CustomPaint(
                painter: _QrCodeMockPainter(seed: redeemed.qrCodeValue),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: FitGoColors.slateBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Mã: ${redeemed.displayCode}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: FitGoColors.orangeFit,
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: () {
                      Clipboard.setData(
                        ClipboardData(text: redeemed.displayCode),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Đã sao chép mã ${redeemed.displayCode}'),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    child: const Icon(
                      Icons.copy_rounded,
                      size: 16,
                      color: FitGoColors.navyFit,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Đổi lúc: ${redeemed.redeemedAtLabel}',
              style: const TextStyle(fontSize: 10.5, color: FitGoColors.slateMuted),
            ),
            const SizedBox(height: 4),
            const Text(
              'Đưa mã QR cho nhân viên tại quầy đối tác hoặc nhập mã khi đặt đơn.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: FitGoColors.slateMuted),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: FitGoColors.navyFit,
              ),
              child: const Text('Đóng & Tiếp tục tập'),
            ),
          ),
        ],
      ),
    );
  }

  /// My Vouchers sheet lists ALL redeemed vouchers from GET /api/v1/vouchers/my
  Future<void> _openMyVouchersSheet() async {
    await widget.store.loadMyVouchers();
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final items = widget.store.redeemedVouchers;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Túi quà của tôi (${items.length} mã)',
                style: const TextStyle(
                  fontFamily: 'Montserrat',
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: FitGoColors.navyFit,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Chọn bất kỳ e-voucher nào bên dưới để mở lại mã QR sử dụng.',
                style: TextStyle(fontSize: 12, color: FitGoColors.slateMuted),
              ),
              const SizedBox(height: 12),
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      'Bạn chưa đổi e-voucher nào. Hãy chọn ưu đãi bên dưới nhé!',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: FitGoColors.slateMuted,
                      ),
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 340),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final rv = items[index];
                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          Navigator.of(ctx).pop();
                          _openQrVoucherDialog(rv);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: FitGoColors.slateBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: FitGoColors.slateBorder),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.qr_code_2,
                                color: FitGoColors.emeraldFit,
                                size: 28,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${rv.voucher.brand} • ${rv.displayCode}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                        color: FitGoColors.navyFit,
                                      ),
                                    ),
                                    Text(
                                      '${rv.voucher.title} • ${rv.redeemedAtLabel}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: FitGoColors.slateMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Text(
                                'Mở QR',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: FitGoColors.orangeFit,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// Immutable FitPoints Ledger sheet (GET /api/v1/wallet/transactions)
  Future<void> _openWalletLedgerSheet() async {
    await widget.store.loadWalletTransactions();
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final txs = widget.store.walletTransactions;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sổ cái Biến động FitPoints (${txs.length})',
                style: const TextStyle(
                  fontFamily: 'Montserrat',
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: FitGoColors.navyFit,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Ghi nhận minh bạch số dư Trước → Sau cho mọi giao dịch tập luyện & đổi quà.',
                style: TextStyle(fontSize: 11.5, color: FitGoColors.slateMuted),
              ),
              const SizedBox(height: 12),
              if (txs.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      'Chưa có giao dịch hoặc đang ở chế độ dự phòng.',
                      style: TextStyle(fontSize: 12, color: FitGoColors.slateMuted),
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 340),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: txs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final tx = txs[idx];
                      final isCredit = tx.amount >= 0;
                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: FitGoColors.slateBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: FitGoColors.slateBorder),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tx.description,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: FitGoColors.navyFit,
                                    ),
                                  ),
                                  Text(
                                    '${tx.createdAtLabel} • ${tx.balanceBefore} → ${tx.balanceAfter} FitPoints',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      color: FitGoColors.slateMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${isCredit ? '+' : ''}${tx.amount} đ',
                              style: TextStyle(
                                fontFamily: 'Montserrat',
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                                color: isCredit
                                    ? FitGoColors.emeraldDark
                                    : FitGoColors.orangeFit,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleVouchers = _selectedCategory == null
        ? widget.store.vouchers
        : widget.store.vouchers
            .where((v) => v.category == _selectedCategory)
            .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // FitPoints Wallet Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: FitGoColors.navyFit,
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x220F172A),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Số dư ví thưởng của bạn',
                        style: TextStyle(fontSize: 11.5, color: Color(0xFFCBD5E1)),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.monetization_on_rounded,
                            color: FitGoColors.orangeFit,
                            size: 22,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${formatPoints(widget.store.fitPoints)} FitPoints',
                            style: const TextStyle(
                              fontFamily: 'Montserrat',
                              fontWeight: FontWeight.w800,
                              fontSize: 20,
                              color: FitGoColors.orangeFit,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      Text(
                        'Hôm nay: ${widget.store.dailyEarnedPoints}/${widget.store.dailyCap} FitPoints',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: Color(0xFF94A3B8),
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _openMyVouchersSheet,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: FitGoColors.navySurface,
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF475569)),
                        ),
                        icon: const Icon(
                          Icons.confirmation_number_outlined,
                          size: 16,
                          color: FitGoColors.emeraldFit,
                        ),
                        label: Text(
                          'Túi quà (${widget.store.redeemedVouchers.length})',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextButton.icon(
                        onPressed: _openWalletLedgerSheet,
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFCBD5E1),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: const Size(0, 26),
                        ),
                        icon: const Icon(Icons.receipt_long_outlined, size: 14),
                        label: const Text(
                          'Lịch sử điểm',
                          style: TextStyle(fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Legal Notice: Non-cash + Daily Cap
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: FitGoColors.emeraldSoft,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: FitGoColors.emeraldFit.withValues(alpha: 0.4),
            ),
          ),
          child: Text(
            'Quy định Reward Hub: FitPoints không quy đổi thành tiền mặt. Áp dụng trần tích điểm ${widget.store.dailyCap} FitPoints/ngày (Daily Cap).',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: FitGoColors.emeraldDark,
            ),
          ),
        ),
        const SizedBox(height: 12),

        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Ưu đãi Đối tác Thực tế (B2B)',
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: FitGoColors.navyFit,
              ),
            ),
            Text(
              'Đổi mã QR ngay',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: FitGoColors.emeraldDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // 3 Category Filter Pills (clean horizontal scroll without bulky chip padding)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _CategoryFilterPill(
                label: 'Tất cả',
                selected: _selectedCategory == null,
                onTap: () => _selectCategory(null),
              ),
              const SizedBox(width: 6),
              ...VoucherCategory.values.map(
                (cat) => Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: _CategoryFilterPill(
                    label: cat.label,
                    selected: _selectedCategory == cat,
                    onTap: () => _selectCategory(cat),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        if (widget.store.isLoadingVouchers)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          ...visibleVouchers.map(
            (v) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x080F172A),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
                border: Border.all(color: FitGoColors.slateBorder),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: v.category == VoucherCategory.fnb
                          ? FitGoColors.emeraldSoft
                          : v.category == VoucherCategory.nutritionRetail
                              ? FitGoColors.orangeSoft
                              : const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      v.category == VoucherCategory.fnb
                          ? Icons.local_cafe_outlined
                          : v.category == VoucherCategory.nutritionRetail
                              ? Icons.shopping_bag_outlined
                              : Icons.checkroom_outlined,
                      color: v.category == VoucherCategory.fnb
                          ? FitGoColors.emeraldDark
                          : v.category == VoucherCategory.nutritionRetail
                              ? FitGoColors.orangeFit
                              : const Color(0xFF1D4ED8),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${v.brand} • ${v.category.label} • Còn ${v.stock}',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: v.category == VoucherCategory.fnb
                                ? FitGoColors.emeraldDark
                                : v.category == VoucherCategory.nutritionRetail
                                    ? FitGoColors.orangeFit
                                    : const Color(0xFF1D4ED8),
                          ),
                        ),
                        Text(
                          v.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                            color: FitGoColors.navyFit,
                          ),
                        ),
                        Text(
                          v.subtitle,
                          style: const TextStyle(
                            fontSize: 11,
                            color: FitGoColors.slateMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 36,
                    child: ElevatedButton(
                      onPressed: (_isPreviewLoading ||
                              widget.store.isRedeemingVoucher ||
                              v.stock <= 0)
                          ? null
                          : () => _openConfirmRedeemDialog(v),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: FitGoColors.orangeFit,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        v.stock <= 0 ? 'Hết lượt' : '${v.costPoints} đ',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _CategoryFilterPill extends StatelessWidget {
  const _CategoryFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? FitGoColors.navyFit : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? FitGoColors.navyFit : FitGoColors.slateBorder,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? Colors.white : FitGoColors.slateText,
            ),
          ),
        ),
      ),
    );
  }
}

class _QrCodeMockPainter extends CustomPainter {
  const _QrCodeMockPainter({required this.seed});

  final String seed;

  @override
  void paint(Canvas canvas, Size size) {
    final dark = Paint()..color = FitGoColors.navyFit;
    final emerald = Paint()..color = FitGoColors.emeraldFit;
    final orange = Paint()..color = FitGoColors.orangeFit;

    final cell = size.width / 10;
    void corner(double x, double y) {
      canvas.drawRect(
        Rect.fromLTWH(x * cell, y * cell, 3 * cell, 3 * cell),
        dark,
      );
      canvas.drawRect(
        Rect.fromLTWH((x + 0.6) * cell, (y + 0.6) * cell, 1.8 * cell, 1.8 * cell),
        Paint()..color = Colors.white,
      );
      canvas.drawRect(
        Rect.fromLTWH((x + 1.0) * cell, (y + 1.0) * cell, 1.0 * cell, 1.0 * cell),
        emerald,
      );
    }

    corner(0, 0);
    corner(7, 0);
    corner(0, 7);

    final hash = seed.codeUnits.fold<int>(0, (acc, c) => acc + c);
    for (int r = 0; r < 10; r++) {
      for (int c = 0; c < 10; c++) {
        final inCorner =
            (r < 3 && c < 3) || (r < 3 && c > 6) || (r > 6 && c < 3);
        if (inCorner) continue;
        if ((r * 7 + c * 11 + hash) % 3 == 0) {
          canvas.drawRect(
            Rect.fromLTWH(c * cell + 1, r * cell + 1, cell - 2, cell - 2),
            (r + c) % 5 == 0 ? orange : dark,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrCodeMockPainter oldDelegate) =>
      oldDelegate.seed != seed;
}
