import 'package:ar_measure/ar_measure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math_64.dart';

AnchorPoint _anchor(String id, double x, double y, double z) =>
    AnchorPoint(id: id, position: Vector3(x, y, z), hitType: HitTestType.plane);

void main() {
  test('LineMeasurement computes distance and formats it', () {
    final line = LineMeasurement(start: _anchor('a', 0, 0, 0), end: _anchor('b', 3, 4, 0));
    expect(line.distanceMeters, 5.0);
    expect(line.formatted(), '5.00 m');
  });

  group('PolygonMeasurement', () {
    test('is not measurable with fewer than 3 points', () {
      final polygon = PolygonMeasurement(points: [_anchor('a', 0, 0, 0), _anchor('b', 1, 0, 0)]);
      expect(polygon.isMeasurable, false);
      expect(polygon.areaSquareMeters, 0);
    });

    test('computes area and perimeter for a closed square', () {
      final polygon = PolygonMeasurement(
        points: [
          _anchor('a', 0, 0, 0),
          _anchor('b', 2, 0, 0),
          _anchor('c', 2, 0, 2),
          _anchor('d', 0, 0, 2),
        ],
      );
      expect(polygon.isMeasurable, true);
      expect(polygon.areaSquareMeters, closeTo(4.0, 1e-9));
      expect(polygon.perimeterMeters, closeTo(8.0, 1e-9));
      expect(polygon.formattedArea(), '4.00 m²');
    });
  });
}
