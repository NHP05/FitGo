import 'package:flutter_test/flutter_test.dart';
import 'package:fitgo_mobile/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('FitGoApp renders 5-tab navigation shell in High-Fi by default',
      (tester) async {
    await tester.pumpWidget(const FitGoApp());
    expect(find.text('Kích hoạt'), findsOneWidget);
    expect(find.text('Lộ trình'), findsOneWidget);
    expect(find.text('AI Pose'), findsOneWidget);
    expect(find.text('Dinh dưỡng'), findsOneWidget);
    expect(find.text('Đổi quà'), findsOneWidget);
    expect(find.text('Chế độ: High-Fi UI'), findsOneWidget);
  });

  testWidgets('Toggling Low-Fi Wireframe updates all 5 tabs cleanly',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FitGoApp());
    await tester.tap(find.text('Chế độ: High-Fi UI'));
    await tester.pump();

    expect(find.text('Chế độ: Low-Fi Wireframe'), findsOneWidget);

    for (final tab in ['Lộ trình', 'AI Pose', 'Dinh dưỡng', 'Đổi quà', 'Kích hoạt']) {
      await tester.tap(find.text(tab));
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
  });
}
