import '../models/anchor_point.dart';
import '../view/ar_measure_controller.dart';
import 'room_scan_result.dart';

/// Chains repeated anchor placements from an [ArMeasureController] into a
/// room outline: walk the perimeter of a room, tapping each corner in
/// order, then call [finish] to get wall lengths, total perimeter, and an
/// estimated floor area.
///
/// This reuses the same anchor-placement plumbing as line/polygon
/// measurement — a room scan is, geometrically, just a polygon walked one
/// wall at a time with a running readout of each wall's length as you go.
class RoomScanController {
  RoomScanController(this.arController);

  /// The underlying AR session controller used to place corner anchors.
  final ArMeasureController arController;

  final List<AnchorPoint> _corners = [];

  /// Corners placed so far, in walk order.
  List<AnchorPoint> get corners => List.unmodifiable(_corners);

  /// Length, in meters, of the wall between the last two placed corners, or
  /// null if fewer than 2 corners have been placed yet.
  double? get currentWallLengthMeters {
    if (_corners.length < 2) return null;
    return _corners[_corners.length - 2].position.distanceTo(_corners.last.position);
  }

  /// Hit-tests at the current reticle position and adds a new corner there.
  ///
  /// Returns null if no AR surface was found (mirrors
  /// [ArMeasureController.placeAnchor]).
  Future<AnchorPoint?> addCorner() async {
    final anchor = await arController.placeAnchor();
    if (anchor != null) {
      _corners.add(anchor);
    }
    return anchor;
  }

  /// Removes the most recently placed corner, if any.
  Future<void> undoLastCorner() async {
    if (_corners.isEmpty) return;
    final removed = _corners.removeLast();
    await arController.removeAnchor(removed.id);
  }

  /// Clears all placed corners and resets the underlying AR anchors.
  Future<void> restart() async {
    _corners.clear();
    await arController.reset();
  }

  /// Finalizes the scan into a [RoomScanResult].
  ///
  /// Set [closeLoop] to false if the user was tracing an open wall run
  /// rather than a closed room (area will be reported as 0).
  RoomScanResult finish({bool closeLoop = true}) {
    return RoomScanResult(corners: List.of(_corners), closed: closeLoop && _corners.length >= 3);
  }
}
