import '../models/measurement_unit.dart';

/// Converts and formats raw metric measurements (as returned by the AR
/// session) into human-readable strings in the caller's preferred unit
/// system.
abstract final class UnitFormatter {
  static const double _metersPerFoot = 0.3048;
  static const double _inchesPerFoot = 12;

  /// Formats a distance given in meters.
  ///
  /// In [MeasurementUnit.metric], distances under 1 meter are shown in
  /// centimeters; otherwise in meters. In [MeasurementUnit.imperial],
  /// distances under 1 foot are shown in inches; otherwise in feet and
  /// inches (e.g. `5' 4.5"`).
  static String formatDistance(
    double meters, {
    MeasurementUnit unit = MeasurementUnit.metric,
    int precision = 2,
  }) {
    if (unit == MeasurementUnit.metric) {
      if (meters < 1) {
        return '${(meters * 100).toStringAsFixed(precision)} cm';
      }
      return '${meters.toStringAsFixed(precision)} m';
    }

    final totalFeet = meters / _metersPerFoot;
    if (totalFeet < 1) {
      final inches = totalFeet * _inchesPerFoot;
      return '${inches.toStringAsFixed(precision)}"';
    }
    final wholeFeet = totalFeet.floor();
    final remainderInches = (totalFeet - wholeFeet) * _inchesPerFoot;
    return '$wholeFeet\' ${remainderInches.toStringAsFixed(precision)}"';
  }

  /// Formats an area given in square meters.
  ///
  /// In [MeasurementUnit.metric] this is square meters; in
  /// [MeasurementUnit.imperial] it is converted to square feet.
  static String formatArea(
    double squareMeters, {
    MeasurementUnit unit = MeasurementUnit.metric,
    int precision = 2,
  }) {
    if (unit == MeasurementUnit.metric) {
      return '${squareMeters.toStringAsFixed(precision)} m²';
    }
    final squareFeet = squareMeters / (_metersPerFoot * _metersPerFoot);
    return '${squareFeet.toStringAsFixed(precision)} ft²';
  }

  /// Converts meters to the raw numeric value in the given unit's primary
  /// display unit (meters for metric, feet for imperial) without any
  /// formatting/rounding, for callers that want to do their own layout.
  static double convertDistance(double meters, MeasurementUnit unit) {
    return unit == MeasurementUnit.metric ? meters : meters / _metersPerFoot;
  }
}
