import 'package:material_ui/material_ui.dart';
import '../data/seed_data.dart';
import '../models/fitgo_models.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';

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
  B2cPlanOption _selectedB2cPlan = FitGoSeedData.b2cPlans.first;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _activateGymCode() {
    final error = widget.store.activateGymCode(_codeController.text);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: FitGoColors.orangeFit,
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã mở khóa FitGo Premium B2B2C từ phòng gym đối tác!'),
        backgroundColor: FitGoColors.emeraldFit,
      ),
    );
  }

  void _simulateQrScan() {
    _codeController.text = 'FITGOGYM26';
    _activateGymCode();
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
                '1. Miễn trừ Trách nhiệm Y khoa (SV1):',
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
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tôi đã hiểu'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final membership = widget.store.membership;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Hero card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: FitGoColors.navyFit,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: FitGoColors.emeraldFit.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Xin chào, ${widget.store.profile.fullName} • Hội viên FitGo',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF34D399),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Kích hoạt đặc quyền FitGo Premium',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Tập có kỷ luật – Nhận quà mỗi ngày. Chọn kích hoạt qua phòng gym đối tác (B2B2C) hoặc gói cá nhân (B2C).',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFFCBD5E1),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Current Membership & Unlocked Benefits (T2)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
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
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => widget.onNavigateTab(1),
                    child: const Text('Đi tới Lộ trình tập hôm nay'),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // T2 BLOCK A: B2B2C GYM SPONSOR CODE (Separated cleanly)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: FitGoColors.emeraldFit.withValues(alpha: 0.55),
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
                          'Khối A: Mã tài trợ Phòng Gym (B2B2C)',
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: FitGoColors.navyFit,
                          ),
                        ),
                        Text(
                          'Mở khóa chính thức FitGo Premium B2B2C (0đ)',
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
                    child: TextField(
                      controller: _codeController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        hintText: 'Nhập mã phòng gym (VD: FITGOGYM26)',
                        hintStyle: const TextStyle(fontSize: 12),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _activateGymCode,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    child: const Text('Kích hoạt'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _simulateQrScan,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: FitGoColors.navyFit,
                    side: const BorderSide(color: FitGoColors.slateBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(
                    Icons.qr_code_scanner,
                    size: 17,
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

        // T2 BLOCK B: B2C DIRECT PERSONAL SUBSCRIPTION (79k / 199k / 599k)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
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
                      'Khối B: Nâng cấp Cá nhân (B2C)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: FitGoColors.orangeFit,
                      ),
                    ),
                  ),
                  const Text(
                    'Dùng thử 7 ngày',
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
              ...FitGoSeedData.b2cPlans.map((plan) {
                final selected = _selectedB2cPlan.id == plan.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _selectedB2cPlan = plan),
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
                child: ElevatedButton(
                  onPressed: () {
                    widget.store.activateB2cPlan(_selectedB2cPlan);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Đã nâng cấp ${_selectedB2cPlan.name} (${_selectedB2cPlan.priceText}${_selectedB2cPlan.periodText})!',
                        ),
                        backgroundColor: FitGoColors.orangeFit,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: FitGoColors.orangeFit,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: Text(
                    'Đăng ký ${_selectedB2cPlan.priceText}${_selectedB2cPlan.periodText}',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // SV1 Legal & Medical Disclaimer Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: FitGoColors.slateBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.privacy_tip_outlined,
                    size: 18,
                    color: FitGoColors.navyFit,
                  ),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Miễn trừ Y khoa & Cam kết Edge AI (SV1)',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: FitGoColors.navyFit,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'AI là trợ lý hỗ trợ kỹ thuật theo chuẩn ACSM, không thay thế PT hoặc bác sĩ. Video camera xử lý 100% trên thiết bị — không gửi lên máy chủ (Luật BVDLCN 91/2025/QH15).',
                style: TextStyle(
                  fontSize: 11.5,
                  color: FitGoColors.slateText,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: _showMedicalDisclaimerDialog,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 28),
                ),
                child: const Text(
                  'Xem chi tiết Tuyên bố Pháp lý & Đạo đức số',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: FitGoColors.emeraldDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
