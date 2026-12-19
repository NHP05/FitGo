import 'package:flutter_test/flutter_test.dart';
import 'package:fitgo_mobile/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('FitGoApp V2 renders 5-tab navigation shell in High-Fi by default',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FitGoApp());
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('AI Pose'), findsOneWidget);
    expect(find.text('Dinh dưỡng'), findsOneWidget);
    expect(find.text('Đổi quà'), findsOneWidget);
    expect(find.text('Tài khoản'), findsOneWidget);
    expect(find.text('Chế độ: High-Fi UI'), findsOneWidget);
    expect(find.text('Bài tập hôm nay'), findsOneWidget);
    expect(find.text('Lựa chọn bài tập'), findsOneWidget);
  });

  testWidgets('Toggling Low-Fi Wireframe and switching tabs works cleanly without errors',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FitGoApp());
    await tester.tap(find.text('Chế độ: High-Fi UI'));
    await tester.pump();

    expect(find.text('Chế độ: Low-Fi Wireframe'), findsOneWidget);

    for (final tab in ['Dinh dưỡng', 'Đổi quà', 'Tài khoản', 'Home']) {
      await tester.tap(find.text(tab));
      await tester.pump();
      expect(tester.takeException(), isNull);
    }

    // Open AI Pose (immersive hides bottom nav), then close back to Home
    await tester.tap(find.text('AI Pose'));
    await tester.pump();
    expect(find.text('Home'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
