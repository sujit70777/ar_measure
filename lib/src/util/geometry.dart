import 'package:vector_math/vector_math_64.dart';

/// Pure, platform-independent 3D geometry helpers used to turn the raw
/// world-space anchor positions reported by the native AR session into the
/// distances and areas shown to the user.
///
/// Keeping this math in Dart (rather than duplicating it in Swift/Kotlin)
/// guarantees iOS and Android report identical numbers for the same anchor
/// positions, and makes the math unit-testable without any AR hardware.
abstract final class Geometry {
  /// Straight-line (Euclidean) distance between two world-space points, in
  /// meters.
  static double distance(Vector3 a, Vector3 b) => a.distanceTo(b);

  /// Total perimeter of the polygon described by [points], in meters.
  ///
  /// If [closed] is true (the default), the edge connecting the last point
  /// back to the first is included.
  static double perimeter(List<Vector3> points, {bool closed = true}) {
    if (points.length < 2) return 0;
    var total = 0.0;
    for (var i = 0; i < points.length - 1; i++) {
      total += distance(points[i], points[i + 1]);
    }
    if (closed) {
      total += distance(points.last, points.first);
    }
    return total;
  }

  /// Area enclosed by the (assumed closed) polygon described by [points],
  /// in square meters.
  ///
  /// Uses Newell's method, a generalization of the 2D shoelace formula that
  /// computes the area of a planar polygon embedded in 3D without requiring
  /// the caller to first project it onto an axis-aligned plane. This makes
  /// it robust to polygons traced on tilted or slightly noisy AR planes
  /// (e.g. a floor that isn't perfectly level in the tracking frame).
  ///
  /// Returns 0 for fewer than 3 points.
  static double polygonArea(List<Vector3> points) {
    if (points.length < 3) return 0;

    var normal = Vector3.zero();
    for (var i = 0; i < points.length; i++) {
      final current = points[i];
      final next = points[(i + 1) % points.length];
      normal.x += (current.y - next.y) * (current.z + next.z);
      normal.y += (current.z - next.z) * (current.x + next.x);
      normal.z += (current.x - next.x) * (current.y + next.y);
    }
    return normal.length / 2;
  }

  /// Projects [points] onto their best-fit horizontal plane (dropping the Y
  /// / "up" axis) and returns 2D (x, z) coordinates suitable for a top-down
  /// floor-plan rendering.
  static List<Vector2> projectToFloorPlan(List<Vector3> points) {
    return points.map((p) => Vector2(p.x, p.z)).toList(growable: false);
  }
}
