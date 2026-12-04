import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'screens/main_shell.dart';
import 'services/fitgo_state_store.dart';
import 'theme/fitgo_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    SemanticsBinding.instance.ensureSemantics();
  }
  runApp(const FitGoApp());
}

class FitGoApp extends StatefulWidget {
  const FitGoApp({super.key});

  @override
  State<FitGoApp> createState() => _FitGoAppState();
}

class _FitGoAppState extends State<FitGoApp> {
  late final FitGoStateStore _store;

  @override
  void initState() {
    super.initState();
    _store = FitGoStateStore();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) => MaterialApp(
        title: 'FitGo — Tập có kỷ luật – Nhận quà mỗi ngày',
        debugShowCheckedModeBanner: false,
        scrollBehavior: const FitGoScrollBehavior(),
        theme: _store.isWireframeMode
            ? FitGoTheme.wireframeTheme
            : FitGoTheme.lightTheme,
        home: MainShell(store: _store),
      ),
    );
  }
}
