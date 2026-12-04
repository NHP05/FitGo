import 'package:material_ui/material_ui.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';
import 'wireframe_primitives.dart';

Future<void> showFitGoAuthDialog(
  BuildContext context,
  FitGoStateStore store,
) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => _AuthDialogContent(store: store),
  );
}

class _AuthDialogContent extends StatefulWidget {
  const _AuthDialogContent({required this.store});

  final FitGoStateStore store;

  @override
  State<_AuthDialogContent> createState() => _AuthDialogContentState();
}

class _AuthDialogContentState extends State<_AuthDialogContent> {
  bool _isRegisterMode = false;
  bool _acceptedDisclaimer = true;
  String? _errorText;

  final _emailCtrl = TextEditingController(text: 'member@fitgo.vn');
  final _passwordCtrl = TextEditingController(text: 'FitGo@2026');
  final _nameCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _errorText = null);
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (email.isEmpty || password.length < 6) {
      setState(() => _errorText = 'Vui lòng nhập email hợp lệ và mật khẩu tối thiểu 6 ký tự.');
      return;
    }

    if (_isRegisterMode) {
      final fullName = _nameCtrl.text.trim();
      if (fullName.length < 2) {
        setState(() => _errorText = 'Vui lòng nhập họ tên đầy đủ.');
        return;
      }
      final res = await widget.store.registerMember(
        email: email,
        password: password,
        fullName: fullName,
        medicalDisclaimerAccepted: _acceptedDisclaimer,
      );
      if (!mounted) return;
      if (!res.success) {
        setState(() => _errorText = res.errorMessage ?? 'Đăng ký thất bại.');
        return;
      }
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        WireframeStyle(widget.store.isWireframeMode).snackBar(
          'Chào mừng ${widget.store.profile.fullName} gia nhập FitGo!',
          highFiBg: FitGoColors.emeraldFit,
        ),
      );
    } else {
      final res = await widget.store.loginWithCredentials(email, password);
      if (!mounted) return;
      if (!res.success) {
        setState(() => _errorText = res.errorMessage ?? 'Đăng nhập thất bại.');
        return;
      }
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        WireframeStyle(widget.store.isWireframeMode).snackBar(
          'Đã đăng nhập: ${widget.store.profile.fullName}',
          highFiBg: FitGoColors.emeraldFit,
        ),
      );
    }
  }

  Future<void> _quickDemoLogin() async {
    setState(() => _errorText = null);
    final res = await widget.store.loginWithCredentials(
      'member@fitgo.vn',
      'FitGo@2026',
    );
    if (!mounted) return;
    if (!res.success) {
      setState(() => _errorText = res.errorMessage ?? 'Không thể kết nối máy chủ.');
      return;
    }
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      WireframeStyle(widget.store.isWireframeMode).snackBar(
        'Đã đăng nhập nhanh Hội viên Demo (member@fitgo.vn).',
        highFiBg: FitGoColors.emeraldFit,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final busy = widget.store.isAuthBusy;
        final wf = WireframeStyle(widget.store.isWireframeMode);
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: wf.enabled
                ? const BorderSide(color: WireframeColors.dashedBorder, width: 1.5)
                : BorderSide.none,
          ),
          title: Row(
            children: [
              Icon(Icons.person_outline, color: wf.accent(FitGoColors.emeraldFit)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _isRegisterMode ? 'Đăng ký Hội viên Mới' : 'Tài khoản Hội viên FitGo',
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
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.store.isAuthenticated) ...[
                  WireframeDashedBox(
                    enabled: wf.enabled,
                    borderRadius: 12,
                    padding: const EdgeInsets.all(10),
                    highFiDecoration: BoxDecoration(
                      color: FitGoColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: FitGoColors.emeraldFit.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.store.profile.fullName,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                  color: wf.ink(FitGoColors.navyFit),
                                ),
                              ),
                              Text(
                                '${widget.store.profile.email} • ${formatPoints(widget.store.fitPoints)} FitPoints',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: wf.muted(FitGoColors.emeraldDark),
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: busy
                              ? null
                              : () {
                                  widget.store.logout();
                                  Navigator.of(context).pop();
                                },
                          child: Text(
                            'Đăng xuất',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: wf.ink(FitGoColors.orangeFit),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('Đăng nhập', style: TextStyle(fontSize: 11.5)),
                        selected: !_isRegisterMode,
                        onSelected: busy
                            ? null
                            : (_) => setState(() {
                                  _isRegisterMode = false;
                                  _errorText = null;
                                }),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('Đăng ký mới', style: TextStyle(fontSize: 11.5)),
                        selected: _isRegisterMode,
                        onSelected: busy
                            ? null
                            : (_) => setState(() {
                                  _isRegisterMode = true;
                                  _errorText = null;
                                  _emailCtrl.text = '';
                                  _passwordCtrl.text = 'FitGo@2026';
                                }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_errorText != null) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFCA5A5)),
                    ),
                    child: Text(
                      _errorText!,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF991B1B),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (_isRegisterMode) ...[
                  TextField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Họ và tên',
                      hintText: 'Nguyễn Văn Tân…',
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email',
                    hintText: 'member@fitgo.vn…',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _passwordCtrl,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Mật khẩu',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                if (_isRegisterMode) ...[
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: _acceptedDisclaimer,
                    onChanged: (v) => setState(() => _acceptedDisclaimer = v ?? true),
                    title: const Text(
                      'Tôi đồng ý Miễn trừ Y khoa & xử lý AI cục bộ trên thiết bị.',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: busy ? null : _quickDemoLogin,
                    icon: Icon(
                      Icons.flash_on,
                      size: 16,
                      color: wf.accent(FitGoColors.orangeFit),
                    ),
                    label: const Text(
                      'Đăng nhập nhanh Hội viên Demo',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.of(context).pop(),
              child: const Text('Đóng'),
            ),
            ElevatedButton(
              onPressed: busy ? null : _submit,
              child: Text(
                busy
                    ? 'Đang xử lý…'
                    : _isRegisterMode
                        ? 'Tạo tài khoản'
                        : 'Đăng nhập',
              ),
            ),
          ],
        );
      },
    );
  }
}
