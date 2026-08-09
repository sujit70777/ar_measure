import 'package:ar_measure/ar_measure.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UnitFormatter.formatDistance', () {
    test('metric distances under 1m show centimeters', () {
      expect(UnitFormatter.formatDistance(0.45), '45.00 cm');
    });

    test('metric distances at or over 1m show meters', () {
      expect(UnitFormatter.formatDistance(1.5), '1.50 m');
    });

    test('imperial distances under 1ft show inches', () {
      expect(UnitFormatter.formatDistance(0.1, unit: MeasurementUnit.imperial), endsWith('"'));
    });

    test('imperial distances over 1ft show feet and inches', () {
      final result = UnitFormatter.formatDistance(1.6, unit: MeasurementUnit.imperial);
      expect(result, contains("'"));
      expect(result, endsWith('"'));
    });

    test('precision controls decimal places', () {
      expect(UnitFormatter.formatDistance(1.23456, precision: 3), '1.235 m');
    });
  });

  group('UnitFormatter.formatArea', () {
    test('metric area is in square meters', () {
      expect(UnitFormatter.formatArea(2.5), '2.50 m²');
    });

    test('imperial area is in square feet', () {
      expect(UnitFormatter.formatArea(1.0, unit: MeasurementUnit.imperial), endsWith('ft²'));
    });
  });

  group('UnitFormatter.convertDistance', () {
    test('metric is a passthrough', () {
      expect(UnitFormatter.convertDistance(2.0, MeasurementUnit.metric), 2.0);
    });

    test('imperial converts meters to feet', () {
      expect(UnitFormatter.convertDistance(0.3048, MeasurementUnit.imperial), closeTo(1.0, 1e-9));
    });
  });
}
