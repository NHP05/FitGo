import 'package:flutter_test/flutter_test.dart';
import 'package:fitgo_mobile/main.dart';

void main() {
  testWidgets('FitGoApp renders 5-tab navigation shell', (tester) async {
    await tester.pumpWidget(const FitGoApp());
    expect(find.text('Kích hoạt'), findsOneWidget);
    expect(find.text('Lộ trình'), findsOneWidget);
    expect(find.text('AI Pose'), findsOneWidget);
    expect(find.text('Dinh dưỡng'), findsOneWidget);
    expect(find.text('Đổi quà'), findsOneWidget);
  });
}
