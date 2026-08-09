/// Cross-platform AR "quick measure" for Flutter.
///
/// Wraps ARKit (iOS) and ARCore (Android) behind a single [ArMeasureView]
/// widget: point the camera, tap to place anchors, and read live
/// world-space distances/areas. Includes a non-AR object-scale reference
/// fallback for devices without ARCore, unit conversion helpers, a
/// measurement-photo export utility, and a simple room-scan mode that
/// chains line measurements into a closed floor plan.
library;

import 'ar_measure_platform_interface.dart';

export 'ar_measure_platform_interface.dart' show ArMeasurePlatform;
export 'src/export/measurement_export.dart';
export 'src/models/anchor_point.dart';
export 'src/models/ar_measure_config.dart';
export 'src/models/ar_tracking_state.dart';
export 'src/models/hit_test_type.dart';
export 'src/models/line_measurement.dart';
export 'src/models/measurement_mode.dart';
export 'src/models/measurement_unit.dart';
export 'src/models/polygon_measurement.dart';
export 'src/models/reticle_update.dart';
export 'src/overlay/ar_measure_overlay.dart';
export 'src/reference_mode/object_reference_calibrator.dart';
export 'src/reference_mode/object_reference_measure_view.dart';
export 'src/room_scan/floor_plan_painter.dart';
export 'src/room_scan/room_scan_controller.dart';
export 'src/room_scan/room_scan_result.dart';
export 'src/util/geometry.dart';
export 'src/util/unit_formatter.dart';
export 'src/view/ar_measure_controller.dart';
export 'src/view/ar_measure_view.dart';

/// Static, plugin-level entry points that aren't tied to a single
/// [ArMeasureView] session.
abstract final class ArMeasure {
  /// Whether this device can run a world-tracking AR session (ARKit on iOS,
  /// ARCore on Android). See [ArMeasurePlatform.isSupported].
  static Future<bool> isSupported() => ArMeasurePlatform.instance.isSupported();

  /// The running platform's version string, for diagnostics.
  static Future<String?> getPlatformVersion() =>
      ArMeasurePlatform.instance.getPlatformVersion();
}
