import 'package:ar_measure/ar_measure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math_64.dart';

AnchorPoint _corner(String id, double x, double z) =>
    AnchorPoint(id: id, position: Vector3(x, 0, z), hitType: HitTestType.plane);

void main() {
  test('closed scans compute walls, perimeter and floor area', () {
    final result = RoomScanResult(
      corners: [_corner('a', 0, 0), _corner('b', 4, 0), _corner('c', 4, 3), _corner('d', 0, 3)],
      closed: true,
    );

    expect(result.walls.length, 4);
    expect(result.totalPerimeterMeters, closeTo(14.0, 1e-9));
    expect(result.floorAreaSquareMeters, closeTo(12.0, 1e-9));
    expect(result.floorPlanPoints.length, 4);
  });

  test('open scans report zero floor area', () {
    final result = RoomScanResult(corners: [_corner('a', 0, 0), _corner('b', 4, 0)], closed: false);
    expect(result.floorAreaSquareMeters, 0);
    expect(result.walls.length, 1);
  });
}
