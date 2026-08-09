import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../models/anchor_point.dart';
import '../models/ar_measure_config.dart';
import '../models/ar_tracking_state.dart';
import '../models/reticle_update.dart';

const String _channelPrefix = 'plugins.ar_measure/view_';
const String _eventChannelPrefix = 'plugins.ar_measure/events_';

/// Controls a single [ArMeasureView]'s native AR session: starting/pausing
/// it, placing and clearing anchors, and streaming tracking state / reticle
/// updates back into Dart.
///
/// Obtained via [ArMeasureView.onControllerCreated]. Must be disposed by
/// the owner (the [ArMeasureView] state does this automatically).
class ArMeasureController {
  ArMeasureController._(this.viewId)
    : _channel = MethodChannel('$_channelPrefix$viewId'),
      _eventChannel = EventChannel('$_eventChannelPrefix$viewId') {
    _eventSubscription = _eventChannel.receiveBroadcastStream().listen(
      _handleEvent,
      onError: (Object error) => _errorController.add(error.toString()),
    );
  }

  /// Creates a controller bound to the platform view identified by
  /// [viewId]. Intended for internal use by [ArMeasureView]; host apps
  /// should not normally need to construct this directly.
  factory ArMeasureController.forViewId(int viewId) => ArMeasureController._(viewId);

  /// The platform view id this controller is bound to.
  final int viewId;

  final MethodChannel _channel;
  final EventChannel _eventChannel;
  late final StreamSubscription<dynamic> _eventSubscription;

  final _trackingStateController = StreamController<ArTrackingState>.broadcast();
  final _reticleController = StreamController<ReticleUpdate>.broadcast();
  final _errorController = StreamController<String>.broadcast();
  final _anchorsController = StreamController<List<AnchorPoint>>.broadcast();

  ArTrackingState _lastTrackingState = ArTrackingState.notAvailable;
  final List<AnchorPoint> _anchors = [];

  /// Emits whenever the AR session's tracking quality changes.
  Stream<ArTrackingState> get trackingState => _trackingStateController.stream;

  /// The most recently reported tracking state.
  ArTrackingState get lastTrackingState => _lastTrackingState;

  /// Emits a continuous stream of hit-test results at the center of the
  /// camera view, for driving a crosshair/reticle overlay.
  Stream<ReticleUpdate> get reticleUpdates => _reticleController.stream;

  /// Emits native-side error/diagnostic messages (session interruptions,
  /// capture failures, etc).
  Stream<String> get errors => _errorController.stream;

  /// Emits the full, up-to-date list of placed anchors whenever one is
  /// added or removed (including by [reset]). This is the source of truth
  /// used to compute [LineMeasurement]/[PolygonMeasurement] for the
  /// overlay and for [RoomScanController].
  Stream<List<AnchorPoint>> get anchors => _anchorsController.stream;

  /// A snapshot of the currently placed anchors, in placement order.
  List<AnchorPoint> get currentAnchors => List.unmodifiable(_anchors);

  void _emitAnchors() {
    if (!_anchorsController.isClosed) {
      _anchorsController.add(List.unmodifiable(_anchors));
    }
  }

  void _handleEvent(dynamic event) {
    if (event is! Map) return;
    switch (event['type']) {
      case 'trackingState':
        _lastTrackingState = arTrackingStateFromWire(event['state'] as String?);
        _trackingStateController.add(_lastTrackingState);
        break;
      case 'reticle':
        _reticleController.add(ReticleUpdate.fromWire(event));
        break;
      case 'error':
        _errorController.add(event['message'] as String? ?? 'Unknown AR error');
        break;
    }
  }

  /// Starts (or restarts) the native AR world-tracking session with the
  /// given [config].
  Future<void> startSession(ArMeasureConfig config) {
    return _channel.invokeMethod<void>('startSession', config.toWire());
  }

  /// Pauses the native AR session (e.g. when the view is backgrounded).
  Future<void> pauseSession() => _channel.invokeMethod<void>('pauseSession');

  /// Resumes a previously paused AR session.
  Future<void> resumeSession() => _channel.invokeMethod<void>('resumeSession');

  /// Performs a hit-test and places a new anchor there.
  ///
  /// If [screenX]/[screenY] (in logical pixels, relative to the view's
  /// top-left) are omitted, the native layer hit-tests at the center of the
  /// view — i.e. wherever the reticle is currently pointing.
  ///
  /// Returns null if no AR surface was found at that location.
  Future<AnchorPoint?> placeAnchor({double? screenX, double? screenY}) async {
    final result = await _channel.invokeMapMethod<dynamic, dynamic>('placeAnchor', {
      if (screenX != null) 'x': screenX,
      if (screenY != null) 'y': screenY,
    });
    if (result == null) return null;
    final anchor = AnchorPoint.fromWire(result);
    _anchors.add(anchor);
    _emitAnchors();
    return anchor;
  }

  /// Removes a previously placed anchor by id.
  Future<void> removeAnchor(String anchorId) async {
    await _channel.invokeMethod<void>('removeAnchor', {'id': anchorId});
    _anchors.removeWhere((a) => a.id == anchorId);
    _emitAnchors();
  }

  /// Clears all anchors and lets the user start a fresh measurement without
  /// tearing down the underlying AR session/tracking state.
  Future<void> reset() async {
    await _channel.invokeMethod<void>('reset');
    _anchors.clear();
    _emitAnchors();
  }

  /// Toggles plane/edge snapping for subsequent hit-tests.
  Future<void> setPlaneSnappingEnabled(bool enabled) {
    return _channel.invokeMethod<void>('setPlaneSnappingEnabled', {'enabled': enabled});
  }

  /// Captures the current *rendered* AR scene — camera passthrough
  /// composited with the native in-scene anchor markers/line, exactly as
  /// visible on screen — as PNG/JPEG-encoded bytes. Used by
  /// [MeasurementExport] to bake the Dart-side readout/branding on top and
  /// produce a shareable "measured" photo.
  Future<Uint8List> captureFrame() async {
    final bytes = await _channel.invokeMethod<Uint8List>('captureFrame');
    if (bytes == null) {
      throw StateError('Native layer returned no frame data.');
    }
    return bytes;
  }

  /// Releases native resources and closes all streams. Safe to call more
  /// than once.
  Future<void> dispose() async {
    await _eventSubscription.cancel();
    await _trackingStateController.close();
    await _reticleController.close();
    await _errorController.close();
    await _anchorsController.close();
  }
}
