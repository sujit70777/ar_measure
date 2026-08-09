import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'ar_measure_platform_interface.dart';

/// An implementation of [ArMeasurePlatform] that uses method channels.
class MethodChannelArMeasure extends ArMeasurePlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('ar_measure');

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>(
      'getPlatformVersion',
    );
    return version;
  }
}
