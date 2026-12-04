import 'package:material_ui/material_ui.dart';
import '../data/seed_data.dart';
import '../models/fitgo_models.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';

class RewardHubScreen extends StatefulWidget {
  const RewardHubScreen({super.key, required this.store});

  final FitGoStateStore store;

  @override
  State<RewardHubScreen> createState() => _RewardHubScreenState();
}

class _RewardHubScreenState extends State<RewardHubScreen> {
  VoucherCategory? _selectedCategory;

  /// T4: MUST open Confirmation Dialog with Before -> After FitPoints balance
  /// BEFORE deducting points.
  void _openConfirmRedeemDialog(VoucherItem voucher) {
    final beforePoints = widget.store.fitPoints;
    if (beforePoints < voucher.costPoints) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Bạn còn thiếu ${voucher.costPoints - beforePoints} FitPoints để đổi ưu đãi ${voucher.brand}.',
          ),
          backgroundColor: FitGoColors.orangeFit,
        ),
      );
      return;
    }

    final afterPoints = beforePoints - voucher.costPoints;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
                    voucher.brand,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: FitGoColors.emeraldDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    voucher.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: FitGoColors.navyFit,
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
                    '$beforePoints → $afterPoints FitPoints',
                    style: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: FitGoColors.orangeFit,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              final redeemed = widget.store.redeemVoucher(voucher);
              Navigator.of(ctx).pop();
              if (redeemed != null) {
                _openQrVoucherDialog(redeemed);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: FitGoColors.orangeFit,
            ),
            child: const Text('Xác nhận đổi'),
          ),
        ],
      ),
    );
  }

  /// T4: Reopen ANY redeemed voucher QR from Túi quà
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
              child: const Text(
                'E-Voucher Hợp Lệ',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: FitGoColors.emeraldDark,
                ),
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
              child: Text(
                'Mã: ${redeemed.qrCodeValue}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: FitGoColors.orangeFit,
                ),
              ),
            ),
            const SizedBox(height: 8),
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
              child: const Text('Đóng'),
            ),
          ),
        ],
      ),
    );
  }

  /// T4: My Vouchers sheet lists ALL redeemed vouchers
  void _openMyVouchersSheet() {
    showModalBottomSheet<void>(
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
                  constraints: const BoxConstraints(maxHeight: 320),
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
                                      '${rv.voucher.brand} • ${rv.qrCodeValue}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                        color: FitGoColors.navyFit,
                                      ),
                                    ),
                                    Text(
                                      rv.voucher.title,
                                      style: const TextStyle(
                                        fontSize: 11.5,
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

  @override
  Widget build(BuildContext context) {
    final visibleVouchers = _selectedCategory == null
        ? FitGoSeedData.vouchers
        : FitGoSeedData.vouchers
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
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Số dư ví FitPoints',
                    style: TextStyle(fontSize: 11.5, color: Color(0xFFCBD5E1)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${widget.store.fitPoints} FitPoints',
                    style: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontWeight: FontWeight.w800,
                      fontSize: 22,
                      color: FitGoColors.orangeFit,
                    ),
                  ),
                  Text(
                    'Hôm nay: ${widget.store.dailyEarnedPoints}/${widget.store.dailyCap} FitPoints',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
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

        // 3 Category Filters (F&B, Dinh dưỡng & Siêu thị, Đồ tập thể thao)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: const Text('Tất cả (8)', style: TextStyle(fontSize: 11)),
                  selected: _selectedCategory == null,
                  onSelected: (_) => setState(() => _selectedCategory = null),
                ),
              ),
              ...VoucherCategory.values.map(
                (cat) => Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(cat.label, style: const TextStyle(fontSize: 11)),
                    selected: _selectedCategory == cat,
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Voucher Cards
        ...visibleVouchers.map(
          (v) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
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
                        '${v.brand} • ${v.category.label}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: FitGoColors.emeraldDark,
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
                ElevatedButton(
                  onPressed: () => _openConfirmRedeemDialog(v),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: FitGoColors.orangeFit,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                  ),
                  child: Text(
                    '${v.costPoints} đ',
                    style: const TextStyle(fontSize: 11.5),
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
