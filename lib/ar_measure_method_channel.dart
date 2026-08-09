import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'ar_measure_platform_interface.dart';

/// An implementation of [ArMeasurePlatform] that uses a global method
/// channel for plugin-level (non-view-bound) calls.
class MethodChannelArMeasure extends ArMeasurePlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('ar_measure');

  @override
  Future<bool> isSupported() async {
    final supported = await methodChannel.invokeMethod<bool>('isSupported');
    return supported ?? false;
  }

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>('getPlatformVersion');
    return version;
  }
}
