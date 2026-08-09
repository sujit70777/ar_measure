/// What kind of AR surface a hit-test result resolved against.
enum HitTestType {
  /// Resolved against a detected plane (most accurate; used for
  /// plane/edge snapping).
  plane,

  /// Resolved against a raw tracked feature point (no plane detected yet
  /// at that location).
  featurePoint,

  /// No AR surface was found at the requested screen location.
  none,
}

/// Parses the raw string sent by the native platform channel into a
/// [HitTestType].
HitTestType hitTestTypeFromWire(String? raw) {
  switch (raw) {
    case 'plane':
      return HitTestType.plane;
    case 'featurePoint':
      return HitTestType.featurePoint;
    default:
      return HitTestType.none;
  }
}
