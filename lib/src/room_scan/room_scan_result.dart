import 'package:vector_math/vector_math_64.dart';

import '../models/anchor_point.dart';
import '../models/line_measurement.dart';
import '../util/geometry.dart';

/// The result of a completed [RoomScanController] session: a chain of wall
/// corners, the wall segments between them, and the resulting floor area.
class RoomScanResult {
  RoomScanResult({required this.corners, required this.closed});

  /// Corner anchors, in the order they were placed while walking the room.
  final List<AnchorPoint> corners;

  /// Whether the last wall (from the last corner back to the first) was
  /// included, forming a closed room outline.
  final bool closed;

  /// Individual wall segments, in placement order.
  List<LineMeasurement> get walls {
    final segments = <LineMeasurement>[];
    for (var i = 0; i < corners.length - 1; i++) {
      segments.add(LineMeasurement(start: corners[i], end: corners[i + 1]));
    }
    if (closed && corners.length > 2) {
      segments.add(LineMeasurement(start: corners.last, end: corners.first));
    }
    return segments;
  }

  /// Sum of all wall lengths, in meters.
  double get totalPerimeterMeters => walls.fold(0, (sum, wall) => sum + wall.distanceMeters);

  /// Enclosed floor area, in square meters. Only meaningful when [closed]
  /// is true and there are at least 3 corners; returns 0 otherwise.
  double get floorAreaSquareMeters {
    if (!closed || corners.length < 3) return 0;
    return Geometry.polygonArea(corners.map((c) => c.position).toList(growable: false));
  }

  /// A top-down (x, z) projection of the corners, suitable for feeding to
  /// [FloorPlanPainter].
  List<Vector2> get floorPlanPoints =>
      Geometry.projectToFloorPlan(corners.map((c) => c.position).toList(growable: false));
}
