import 'measurement_mode.dart';
import 'measurement_unit.dart';

/// Configuration passed to an [ArMeasureView] when its AR session starts.
class ArMeasureConfig {
  const ArMeasureConfig({
    this.mode = MeasurementMode.line,
    this.unit = MeasurementUnit.metric,
    this.precision = 2,
    this.planeSnappingEnabled = true,
    this.showFeaturePoints = false,
  });

  /// Whether the session is taking a two-point line measurement or building
  /// up a closed polygon.
  final MeasurementMode mode;

  /// The unit system used when formatting distances/areas for display.
  final MeasurementUnit unit;

  /// Number of decimal places to show when formatting measurements.
  final int precision;

  /// When true, hit-tests prefer snapping to detected planes/edges over raw
  /// feature points, trading a small amount of latency for accuracy.
  final bool planeSnappingEnabled;

  /// When true, the native layer also visualizes raw tracked feature
  /// points (useful for debugging tracking quality).
  final bool showFeaturePoints;

  /// Returns a copy of this config with the given fields replaced.
  ArMeasureConfig copyWith({
    MeasurementMode? mode,
    MeasurementUnit? unit,
    int? precision,
    bool? planeSnappingEnabled,
    bool? showFeaturePoints,
  }) {
    return ArMeasureConfig(
      mode: mode ?? this.mode,
      unit: unit ?? this.unit,
      precision: precision ?? this.precision,
      planeSnappingEnabled: planeSnappingEnabled ?? this.planeSnappingEnabled,
      showFeaturePoints: showFeaturePoints ?? this.showFeaturePoints,
    );
  }

  /// Serializes this config for the `creationParams` of the platform view
  /// and for the `startSession` method call.
  Map<String, dynamic> toWire() {
    return <String, dynamic>{
      'mode': mode.name,
      'planeSnappingEnabled': planeSnappingEnabled,
      'showFeaturePoints': showFeaturePoints,
    };
  }
}
