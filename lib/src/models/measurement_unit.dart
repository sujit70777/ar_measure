/// The unit system used to format distances and areas returned by
/// [ArMeasure].
enum MeasurementUnit {
  /// Metric units: meters/centimeters for distance, square meters for area.
  metric,

  /// Imperial units: feet/inches for distance, square feet for area.
  imperial;

  /// Convenience toggle between [metric] and [imperial].
  MeasurementUnit get toggled =>
      this == MeasurementUnit.metric ? MeasurementUnit.imperial : MeasurementUnit.metric;
}
