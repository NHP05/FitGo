import 'package:material_ui/material_ui.dart';
import '../data/seed_data.dart';
import '../models/fitgo_models.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';
import '../widgets/auth_modal.dart';
import '../widgets/wireframe_primitives.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({
    super.key,
    required this.store,
    required this.onOpenUpgrade,
  });

  final FitGoStateStore store;
  final VoidCallback onOpenUpgrade;

  Future<void> _openEditProfileDialog(BuildContext context) async {
    final p = store.profile;
    final nameCtrl = TextEditingController(text: p.fullName);
    final emailCtrl = TextEditingController(text: p.email);
    final heightCtrl = TextEditingController(
      text: p.heightCm?.toString() ?? '',
    );
    final weightCtrl = TextEditingController(
      text: p.weightKg != null
          ? (p.weightKg == p.weightKg!.roundToDouble()
              ? p.weightKg!.toInt().toString()
              : p.weightKg.toString())
          : '',
    );
    final ageCtrl = TextEditingController(text: p.age?.toString() ?? '');
    var gender = p.gender ?? GenderOption.male;
    var goal = FitGoSeedData.fitnessGoals.contains(p.goal)
        ? p.goal
        : FitGoSeedData.fitnessGoals.first;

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
              'Chỉnh sửa hồ sơ cá nhân',
              style: TextStyle(
                fontFamily: wf.headingFont,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Họ và tên'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: emailCtrl,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: heightCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Cao (cm)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: weightCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Nặng (kg)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: ageCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Tuổi',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<GenderOption>(
                    initialValue: gender,
                    decoration: const InputDecoration(labelText: 'Giới tính'),
                    items: GenderOption.values
                        .map(
                          (g) => DropdownMenuItem(
                            value: g,
                            child: Text(g.label),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => gender = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: goal,
                    decoration: const InputDecoration(labelText: 'Mục tiêu'),
                    items: FitGoSeedData.fitnessGoals
                        .map(
                          (g) => DropdownMenuItem(
                            value: g,
                            child: Text(g),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => goal = v);
                    },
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
                onPressed: () async {
                  final res = await store.saveProfileV2Remote(
                    fullName: nameCtrl.text.trim().isNotEmpty
                        ? nameCtrl.text.trim()
                        : null,
                    email: emailCtrl.text.trim().isNotEmpty
                        ? emailCtrl.text.trim()
                        : null,
                    heightCm: int.tryParse(heightCtrl.text.trim()),
                    weightKg: double.tryParse(
                      weightCtrl.text.trim().replaceAll(',', '.'),
                    ),
                    age: int.tryParse(ageCtrl.text.trim()),
                    gender: gender,
                    fitnessGoal: goal,
                  );
                  if (!ctx.mounted) return;
                  Navigator.of(ctx).pop();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    wf.snackBar(
                      res.success
                          ? 'Đã lưu thông tin hồ sơ cá nhân.'
                          : (res.errorMessage ?? 'Cập nhật hồ sơ thất bại.'),
                      highFiBg: res.success
                          ? FitGoColors.emeraldFit
                          : FitGoColors.orangeFit,
                    ),
                  );
                },
                style: wf.primaryButtonStyle(highFiBg: FitGoColors.emeraldFit),
                child: const Text('Lưu thay đổi'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmCancelAutoRenew(BuildContext context) async {
    final wf = WireframeStyle(store.isWireframeMode);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hủy tự động gia hạn gói tháng?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        content: Text(
          'FitGo sẽ ngừng trừ phí ở kỳ tiếp theo. Bạn vẫn giữ nguyên toàn bộ quyền lợi Premium đến hết ngày ${FitGoStateStore.formatDateShort(store.profile.membershipExpiresAtIso)}.',
          style: const TextStyle(fontSize: 12.5, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Giữ nguyên'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: wf.primaryButtonStyle(highFiBg: FitGoColors.orangeFit),
            child: const Text('Xác nhận hủy gia hạn'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final res = await store.cancelAutoRenewRemote();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      wf.snackBar(
        res.success
            ? (res.data ?? 'Đã tắt tự động gia hạn.')
            : (res.errorMessage ?? 'Không thể hủy gia hạn.'),
        highFiBg:
            res.success ? FitGoColors.emeraldFit : FitGoColors.orangeFit,
      ),
    );
  }

  Future<void> _confirmWipeAccountData(BuildContext context) async {
    final wf = WireframeStyle(store.isWireframeMode);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Xóa toàn bộ dữ liệu tài khoản?',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            color: Color(0xFFDC2626),
          ),
        ),
        content: const Text(
          'Hành động này KHÔNG THỂ HOÀN TÁC. Hệ thống sẽ xóa sạch lịch sử tập luyện, nhật ký dinh dưỡng, voucher đã đổi, số dư FitPoints, liên kết ngân hàng và đưa tài khoản về trạng thái ban đầu.',
          style: TextStyle(fontSize: 12.5, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: wf.primaryButtonStyle(highFiBg: const Color(0xFFDC2626)),
            child: const Text('Xóa vĩnh viễn dữ liệu'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final res = await store.wipeAccountDataRemote();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      wf.snackBar(
        res.success
            ? 'Đã xóa toàn bộ dữ liệu cá nhân theo quyền được lãng quên.'
            : (res.errorMessage ?? 'Không thể xóa dữ liệu.'),
        highFiBg:
            res.success ? FitGoColors.navyFit : FitGoColors.orangeFit,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = store.profile;
    final isWf = store.isWireframeMode;
    final wf = WireframeStyle(isWf);

    final bodyLine = p.hasBodyProfile
        ? '${p.heightCm} cm · ${p.weightKg?.toStringAsFixed(0)} kg · ${p.age} tuổi · BMI ${p.bmi?.toStringAsFixed(1)}'
        : 'Chưa cập nhật chỉ số cơ thể';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tài khoản',
            style: TextStyle(
              fontFamily: wf.headingFont,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: wf.ink(FitGoColors.navyFit),
            ),
          ),
          const SizedBox(height: 12),

          // Card 1: Personal Profile
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: wf.border(FitGoColors.slateBorder)),
              boxShadow: isWf ? null : FitGoColors.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Hồ sơ cá nhân',
                      style: TextStyle(
                        fontFamily: wf.headingFont,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: wf.ink(FitGoColors.navyFit),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: store.isPremium
                            ? wf.softSurface(FitGoColors.emeraldSoft)
                            : wf.softSurface(FitGoColors.slateBg),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: store.isPremium
                              ? wf.border(FitGoColors.emeraldFit)
                              : wf.border(FitGoColors.slateBorder),
                        ),
                      ),
                      child: Text(
                        store.isPremium ? 'Premium' : 'Free',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: store.isPremium
                              ? wf.ink(FitGoColors.emeraldDark)
                              : wf.ink(FitGoColors.slateMuted),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _InfoRow(label: 'Họ và tên', value: p.fullName),
                _InfoRow(label: 'Email', value: p.email),
                _InfoRow(label: 'Chỉ số cơ thể', value: bodyLine),
                _InfoRow(label: 'Mục tiêu', value: p.goal),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 38,
                  child: OutlinedButton.icon(
                    onPressed: () => _openEditProfileDialog(context),
                    icon: const Icon(Icons.edit_outlined, size: 15),
                    label: const Text('Chỉnh sửa hồ sơ'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Card 2: Subscription Plan
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: wf.border(FitGoColors.slateBorder)),
              boxShadow: isWf ? null : FitGoColors.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Gói dịch vụ',
                  style: TextStyle(
                    fontFamily: wf.headingFont,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: wf.ink(FitGoColors.navyFit),
                  ),
                ),
                const SizedBox(height: 8),
                _InfoRow(label: 'Hạng hiện tại', value: store.membership.title),
                if (store.isPremium) ...[
                  if (p.linkedBankDisplay != null)
                    _InfoRow(
                      label: 'Ngân hàng liên kết',
                      value: p.linkedBankDisplay!,
                    )
                  else if (store.membership.partnerGymName != null)
                    _InfoRow(
                      label: 'Phòng gym tài trợ',
                      value: store.membership.partnerGymName!,
                    ),
                  _InfoRow(
                    label: 'Ngày hết hạn',
                    value:
                        '${FitGoStateStore.formatDateShort(p.membershipExpiresAtIso)} (còn ${p.daysRemaining ?? 0} ngày)',
                  ),
                  _InfoRow(
                    label: 'Tự động gia hạn',
                    value: p.autoRenew ? 'Đang bật (79.000đ/tháng)' : 'Đã hủy gia hạn',
                  ),
                ] else ...[
                  _InfoRow(
                    label: 'Lượt AI Pose',
                    value: 'Còn ${store.aiTurnsRemaining}/10 lượt miễn phí',
                  ),
                ],
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 40,
                  child: ElevatedButton(
                    onPressed: onOpenUpgrade,
                    style: wf.primaryButtonStyle(
                      highFiBg: store.isPremium
                          ? FitGoColors.emeraldFit
                          : FitGoColors.orangeFit,
                    ),
                    child: Text(
                      store.isPremium
                          ? 'Xem bảng quyền lợi gói'
                          : 'Nâng cấp Premium',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 36,
                        child: OutlinedButton.icon(
                          onPressed: () => showFitGoAuthDialog(context, store),
                          icon: const Icon(Icons.switch_account_outlined, size: 15),
                          label: Text(
                            store.isAuthenticated
                                ? 'Đổi tài khoản'
                                : 'Đăng nhập / Đăng ký',
                          ),
                        ),
                      ),
                    ),
                    if (store.isAuthenticated) ...[
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 36,
                        child: OutlinedButton(
                          onPressed: store.logout,
                          child: const Text('Đăng xuất'),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Card 3: Settings & Privacy Controls
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: wf.border(FitGoColors.slateBorder)),
              boxShadow: isWf ? null : FitGoColors.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cài đặt & Quyền riêng tư',
                  style: TextStyle(
                    fontFamily: wf.headingFont,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: wf.ink(FitGoColors.navyFit),
                  ),
                ),
                const SizedBox(height: 10),
                if (store.isPremium && p.autoRenew) ...[
                  SizedBox(
                    width: double.infinity,
                    height: 38,
                    child: OutlinedButton.icon(
                      onPressed: store.isCheckingOutB2c
                          ? null
                          : () => _confirmCancelAutoRenew(context),
                      icon: const Icon(Icons.cancel_outlined, size: 16),
                      label: const Text('Hủy gói tháng (tắt gia hạn)'),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                SizedBox(
                  width: double.infinity,
                  height: 38,
                  child: OutlinedButton.icon(
                    onPressed: store.isWipingData
                        ? null
                        : () => _confirmWipeAccountData(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: wf.ink(const Color(0xFFDC2626)),
                      side: BorderSide(
                        color: isWf
                            ? WireframeColors.dashedBorder
                            : const Color(0xFFFCA5A5),
                      ),
                    ),
                    icon: const Icon(Icons.delete_forever_outlined, size: 16),
                    label: Text(
                      store.isWipingData
                          ? 'Đang xóa dữ liệu…'
                          : 'Xóa dữ liệu tài khoản',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                color: FitGoColors.slateMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: FitGoColors.navyFit,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
