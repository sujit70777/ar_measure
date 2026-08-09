import '../util/geometry.dart';
import 'anchor_point.dart';
import 'measurement_unit.dart';
import '../util/unit_formatter.dart';

/// A completed or in-progress point-to-point measurement between two
/// anchors.
class LineMeasurement {
  LineMeasurement({required this.start, required this.end});

  /// The first anchor placed.
  final AnchorPoint start;

  /// The second anchor placed.
  final AnchorPoint end;

  /// Straight-line distance between [start] and [end], in meters.
  double get distanceMeters => Geometry.distance(start.position, end.position);

  /// A formatted, human-readable distance string, e.g. `"1.42 m"` or
  /// `"4' 8.00""`.
  String formatted({MeasurementUnit unit = MeasurementUnit.metric, int precision = 2}) {
    return UnitFormatter.formatDistance(distanceMeters, unit: unit, precision: precision);
  }

  @override
  String toString() => 'LineMeasurement(${distanceMeters.toStringAsFixed(3)}m)';
}
