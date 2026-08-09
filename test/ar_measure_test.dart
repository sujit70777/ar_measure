import 'package:ar_measure/ar_measure.dart';
import 'package:ar_measure/ar_measure_method_channel.dart';
import 'package:ar_measure/ar_measure_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockArMeasurePlatform with MockPlatformInterfaceMixin implements ArMeasurePlatform {
  bool supported = true;

  @override
  Future<bool> isSupported() => Future.value(supported);

  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final ArMeasurePlatform initialPlatform = ArMeasurePlatform.instance;

  test('$MethodChannelArMeasure is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelArMeasure>());
  });

  test('ArMeasure.isSupported delegates to the platform implementation', () async {
    final mock = MockArMeasurePlatform();
    ArMeasurePlatform.instance = mock;
    expect(await ArMeasure.isSupported(), true);

    mock.supported = false;
    expect(await ArMeasure.isSupported(), false);
  });

  test('ArMeasure.getPlatformVersion delegates to the platform implementation', () async {
    ArMeasurePlatform.instance = MockArMeasurePlatform();
    expect(await ArMeasure.getPlatformVersion(), '42');
  });
}
