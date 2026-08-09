import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'ar_measure_method_channel.dart';

abstract class ArMeasurePlatform extends PlatformInterface {
  /// Constructs a ArMeasurePlatform.
  ArMeasurePlatform() : super(token: _token);

  static final Object _token = Object();

  static ArMeasurePlatform _instance = MethodChannelArMeasure();

  /// The default instance of [ArMeasurePlatform] to use.
  ///
  /// Defaults to [MethodChannelArMeasure].
  static ArMeasurePlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [ArMeasurePlatform] when
  /// they register themselves.
  static set instance(ArMeasurePlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
