import 'package:vector_math/vector_math_64.dart';

import 'ar_tracking_state.dart';
import 'hit_test_type.dart';

/// A continuous hit-test result at the center of the camera view, used to
/// drive the crosshair/reticle overlay and preview where the next anchor
/// would land before the user taps.
class ReticleUpdate {
  const ReticleUpdate({
    required this.trackingState,
    required this.hitType,
    this.position,
  });

  /// Current AR tracking quality.
  final ArTrackingState trackingState;

  /// World-space position the reticle would place an anchor at, or null if
  /// no surface is currently found at the screen center.
  final Vector3? position;

  /// What kind of surface [position] resolved against.
  final HitTestType hitType;

  /// Whether tapping now would successfully place an anchor.
  bool get canPlaceAnchor => position != null && hitType != HitTestType.none;

  factory ReticleUpdate.fromWire(Map<dynamic, dynamic> map) {
    final hasPosition = map['x'] != null && map['y'] != null && map['z'] != null;
    return ReticleUpdate(
      trackingState: arTrackingStateFromWire(map['trackingState'] as String?),
      hitType: hitTestTypeFromWire(map['hitType'] as String?),
      position: hasPosition
          ? Vector3(
              (map['x'] as num).toDouble(),
              (map['y'] as num).toDouble(),
              (map['z'] as num).toDouble(),
            )
          : null,
    );
  }
}
