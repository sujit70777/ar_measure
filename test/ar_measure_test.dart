import 'package:flutter_test/flutter_test.dart';
import 'package:ar_measure/ar_measure.dart';
import 'package:ar_measure/ar_measure_platform_interface.dart';
import 'package:ar_measure/ar_measure_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockArMeasurePlatform
    with MockPlatformInterfaceMixin
    implements ArMeasurePlatform {
  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final ArMeasurePlatform initialPlatform = ArMeasurePlatform.instance;

  test('$MethodChannelArMeasure is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelArMeasure>());
  });

  test('getPlatformVersion', () async {
    ArMeasure arMeasurePlugin = ArMeasure();
    MockArMeasurePlatform fakePlatform = MockArMeasurePlatform();
    ArMeasurePlatform.instance = fakePlatform;

    expect(await arMeasurePlugin.getPlatformVersion(), '42');
  });
}
