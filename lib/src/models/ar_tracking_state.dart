/// Mirrors ARKit's `ARCamera.TrackingState` / ARCore's `TrackingState`.
///
/// Host apps should generally only allow placing anchors while the state is
/// [ArTrackingState.normal]; show guidance to the user otherwise (e.g. "move
/// your device slowly" or "not enough light/texture").
enum ArTrackingState {
  /// Tracking has not started, or the AR capability check failed.
  notAvailable,

  /// The session is tracking, but pose accuracy is degraded (e.g. fast
  /// motion, low light, or a too-uniform surface).
  limited,

  /// Tracking quality is good and anchors placed now will be accurate.
  normal,
}

/// Parses the raw string sent by the native platform channel into an
/// [ArTrackingState].
ArTrackingState arTrackingStateFromWire(String? raw) {
  switch (raw) {
    case 'normal':
      return ArTrackingState.normal;
    case 'limited':
      return ArTrackingState.limited;
    default:
      return ArTrackingState.notAvailable;
  }
}
