import 'package:vector_math/vector_math_64.dart';

import 'hit_test_type.dart';

/// A single tapped point in the AR world, expressed in meters in the AR
/// session's world-tracking coordinate space.
class AnchorPoint {
  AnchorPoint({
    required this.id,
    required this.position,
    required this.hitType,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  /// A session-unique identifier assigned by the native platform.
  final String id;

  /// World-space position in meters (x: right, y: up, z: toward viewer),
  /// matching ARKit/ARCore's right-handed world coordinate convention.
  final Vector3 position;

  /// What kind of AR surface this anchor was resolved against.
  final HitTestType hitType;

  /// When this anchor was placed.
  final DateTime timestamp;

  /// Builds an [AnchorPoint] from the map sent over the platform channel.
  factory AnchorPoint.fromWire(Map<dynamic, dynamic> map) {
    return AnchorPoint(
      id: map['id'] as String,
      position: Vector3(
        (map['x'] as num).toDouble(),
        (map['y'] as num).toDouble(),
        (map['z'] as num).toDouble(),
      ),
      hitType: hitTestTypeFromWire(map['hitType'] as String?),
    );
  }

  @override
  bool operator ==(Object other) => other is AnchorPoint && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'AnchorPoint(id: $id, position: $position, hitType: $hitType)';
}
