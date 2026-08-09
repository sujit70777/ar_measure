import 'package:ar_measure/ar_measure.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('MeasurementUnit.toggled flips between metric and imperial', () {
    expect(MeasurementUnit.metric.toggled, MeasurementUnit.imperial);
    expect(MeasurementUnit.imperial.toggled, MeasurementUnit.metric);
  });

  test('arTrackingStateFromWire parses known values and defaults safely', () {
    expect(arTrackingStateFromWire('normal'), ArTrackingState.normal);
    expect(arTrackingStateFromWire('limited'), ArTrackingState.limited);
    expect(arTrackingStateFromWire('notAvailable'), ArTrackingState.notAvailable);
    expect(arTrackingStateFromWire(null), ArTrackingState.notAvailable);
    expect(arTrackingStateFromWire('garbage'), ArTrackingState.notAvailable);
  });

  test('hitTestTypeFromWire parses known values and defaults safely', () {
    expect(hitTestTypeFromWire('plane'), HitTestType.plane);
    expect(hitTestTypeFromWire('featurePoint'), HitTestType.featurePoint);
    expect(hitTestTypeFromWire(null), HitTestType.none);
    expect(hitTestTypeFromWire('garbage'), HitTestType.none);
  });

  test('AnchorPoint.fromWire parses a platform channel map', () {
    final anchor = AnchorPoint.fromWire({'id': 'x1', 'x': 1.0, 'y': 2, 'z': 3.5, 'hitType': 'plane'});
    expect(anchor.id, 'x1');
    expect(anchor.position.x, 1.0);
    expect(anchor.position.y, 2.0);
    expect(anchor.position.z, 3.5);
    expect(anchor.hitType, HitTestType.plane);
  });

  test('AnchorPoint equality is based on id', () {
    final a = AnchorPoint.fromWire({'id': 'x1', 'x': 0, 'y': 0, 'z': 0, 'hitType': 'plane'});
    final b = AnchorPoint.fromWire({'id': 'x1', 'x': 9, 'y': 9, 'z': 9, 'hitType': 'featurePoint'});
    expect(a, b);
  });

  test('ArMeasureConfig.toWire only sends native-relevant fields', () {
    const config = ArMeasureConfig(mode: MeasurementMode.polygon, planeSnappingEnabled: false);
    final wire = config.toWire();
    expect(wire['mode'], 'polygon');
    expect(wire['planeSnappingEnabled'], false);
    expect(wire.containsKey('unit'), false);
    expect(wire.containsKey('precision'), false);
  });

  test('ArMeasureConfig.copyWith overrides only given fields', () {
    const config = ArMeasureConfig();
    final updated = config.copyWith(unit: MeasurementUnit.imperial);
    expect(updated.unit, MeasurementUnit.imperial);
    expect(updated.mode, config.mode);
    expect(updated.precision, config.precision);
  });
}
