import '../util/geometry.dart';
import '../util/unit_formatter.dart';
import 'anchor_point.dart';
import 'measurement_unit.dart';

/// A closed (or in-progress) polygon area measurement built from three or
/// more anchors.
class PolygonMeasurement {
  PolygonMeasurement({required this.points});

  /// The anchors that make up the polygon, in placement order.
  final List<AnchorPoint> points;

  List<AnchorPoint> get _positions => points;

  /// Total perimeter of the polygon, in meters. Treats the shape as closed
  /// (connects the last point back to the first) once there are at least 3
  /// points.
  double get perimeterMeters => Geometry.perimeter(
    _positions.map((p) => p.position).toList(growable: false),
    closed: points.length >= 3,
  );

  /// Enclosed area of the polygon, in square meters. Returns 0 until a
  /// third point has been placed.
  double get areaSquareMeters =>
      Geometry.polygonArea(_positions.map((p) => p.position).toList(growable: false));

  /// Whether this polygon has enough points to compute a non-zero area.
  bool get isMeasurable => points.length >= 3;

  /// A formatted, human-readable area string, e.g. `"3.20 m²"`.
  String formattedArea({MeasurementUnit unit = MeasurementUnit.metric, int precision = 2}) {
    return UnitFormatter.formatArea(areaSquareMeters, unit: unit, precision: precision);
  }

  /// A formatted, human-readable perimeter string.
  String formattedPerimeter({MeasurementUnit unit = MeasurementUnit.metric, int precision = 2}) {
    return UnitFormatter.formatDistance(perimeterMeters, unit: unit, precision: precision);
  }

  @override
  String toString() =>
      'PolygonMeasurement(${points.length} points, ${areaSquareMeters.toStringAsFixed(3)}m²)';
}
