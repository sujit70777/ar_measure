// This is a basic Flutter integration test.
//
// Since integration tests run in a full Flutter application, they can interact
// with the host side of a plugin implementation, unlike Dart unit tests.
//
// For more information about Flutter integration tests, please see
// https://flutter.dev/to/integration-testing

import 'package:ar_measure/ar_measure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('isSupported reports a bool', (WidgetTester tester) async {
    final supported = await ArMeasure.isSupported();
    expect(supported, isA<bool>());
  });

  testWidgets('getPlatformVersion reports a non-empty string', (WidgetTester tester) async {
    final version = await ArMeasure.getPlatformVersion();
    expect(version?.isNotEmpty, true);
  });
}
