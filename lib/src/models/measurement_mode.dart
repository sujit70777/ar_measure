/// The kind of measurement an [ArMeasureView] session is currently taking.
enum MeasurementMode {
  /// Point-to-point distance between exactly two anchors.
  line,

  /// A closed polygon (three or more anchors) used to compute a perimeter
  /// and an enclosed area.
  polygon,
}
