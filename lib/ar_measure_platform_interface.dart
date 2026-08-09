import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'ar_measure_method_channel.dart';

/// The interface that platform-specific implementations of `ar_measure`
/// must implement.
///
/// This only covers plugin-global, non-view-bound calls (currently just the
/// device AR capability check). Per-session calls (starting/pausing the AR
/// session, placing anchors, streaming tracking state, etc.) are made
/// directly by [ArMeasureController] against the `MethodChannel`/
/// `EventChannel` pair created for each [ArMeasureView] instance, matching
/// the pattern used by other `PlatformView`-based plugins (e.g.
/// `google_maps_flutter`, `webview_flutter`): there is exactly one native
/// AR session per view, so routing every call through a single global
/// platform-interface singleton would add indirection without adding
/// testability.
abstract class ArMeasurePlatform extends PlatformInterface {
  /// Constructs an ArMeasurePlatform.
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

  /// Whether this device can run a world-tracking AR session, i.e. ARKit on
  /// a supported iOS device, or ARCore ("Google Play Services for AR")
  /// installed and supported on Android.
  ///
  /// Host apps should check this before showing [ArMeasureView] and fall
  /// back to a manual-entry or [ArMeasureView.isSupported]-gated UI (such
  /// as the bundled object-scale reference mode) when it returns false.
  Future<bool> isSupported() {
    throw UnimplementedError('isSupported() has not been implemented.');
  }

  /// The running platform's identifier, e.g. `"iOS 17.4"` / `"Android
  /// 14 (API 34)"`. Primarily useful for diagnostics/bug reports.
  Future<String?> getPlatformVersion() {
    throw UnimplementedError('getPlatformVersion() has not been implemented.');
  }
}
