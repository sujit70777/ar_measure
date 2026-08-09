import 'package:ar_measure_example/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const channel = MethodChannel('ar_measure');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        if (call.method == 'isSupported') return false;
        return null;
      },
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    );
  });

  testWidgets('Home screen renders and reports AR support', (WidgetTester tester) async {
    await tester.pumpWidget(const ArMeasureExampleApp());
    await tester.pumpAndSettle();

    expect(find.text('ar_measure example'), findsOneWidget);
    expect(find.textContaining('No AR support detected'), findsOneWidget);
  });
}
