import 'package:ar_measure/ar_measure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math_64.dart';

void main() {
  group('Geometry.distance', () {
    test('computes Euclidean distance', () {
      expect(Geometry.distance(Vector3(0, 0, 0), Vector3(3, 4, 0)), 5.0);
    });
  });

  group('Geometry.perimeter', () {
    test('sums open segments when not closed', () {
      final points = [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0)];
      expect(Geometry.perimeter(points, closed: false), closeTo(2.0, 1e-9));
    });

    test('adds the closing edge when closed', () {
      final points = [
        Vector3(0, 0, 0),
        Vector3(1, 0, 0),
        Vector3(1, 1, 0),
        Vector3(0, 1, 0),
      ];
      expect(Geometry.perimeter(points), closeTo(4.0, 1e-9));
    });

    test('returns 0 for fewer than 2 points', () {
      expect(Geometry.perimeter([Vector3(0, 0, 0)]), 0);
    });
  });

  group('Geometry.polygonArea', () {
    test('returns 0 for fewer than 3 points', () {
      expect(Geometry.polygonArea([Vector3(0, 0, 0), Vector3(1, 0, 0)]), 0);
    });

    test('computes the area of a unit square on the XZ plane', () {
      final square = [
        Vector3(0, 0, 0),
        Vector3(1, 0, 0),
        Vector3(1, 0, 1),
        Vector3(0, 0, 1),
      ];
      expect(Geometry.polygonArea(square), closeTo(1.0, 1e-9));
    });

    test('computes the area of a 2x3 rectangle', () {
      final rect = [
        Vector3(0, 0, 0),
        Vector3(2, 0, 0),
        Vector3(2, 0, 3),
        Vector3(0, 0, 3),
      ];
      expect(Geometry.polygonArea(rect), closeTo(6.0, 1e-9));
    });
  });

  group('Geometry.projectToFloorPlan', () {
    test('drops the Y axis', () {
      final projected = Geometry.projectToFloorPlan([Vector3(1, 5, 2), Vector3(3, -1, 4)]);
      expect(projected[0].x, 1);
      expect(projected[0].y, 2);
      expect(projected[1].x, 3);
      expect(projected[1].y, 4);
    });
  });
}
