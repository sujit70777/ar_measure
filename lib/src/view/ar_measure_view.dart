import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../ar_measure_platform_interface.dart';
import '../models/ar_measure_config.dart';
import 'ar_measure_controller.dart';

const String _viewType = 'plugins.ar_measure/ar_view';

/// A widget that hosts the native AR camera session (ARKit on iOS, ARCore
/// on Android) via a `PlatformView`.
///
/// This widget only renders the camera feed and does AR tracking/hit-testing
/// natively; anchor markers, the reticle, and the live distance/area
/// readout are ordinary Flutter widgets drawn on top (see
/// `ArMeasureOverlay`), so the UI is fully themeable from Dart.
///
/// Always check [ArMeasureView.isSupported] before building this widget —
/// on devices without ARCore/ARKit support it will fail to create the
/// native view. Use the bundled `ObjectReferenceMeasureView` as a fallback.
class ArMeasureView extends StatefulWidget {
  const ArMeasureView({
    super.key,
    this.config = const ArMeasureConfig(),
    this.onControllerCreated,
    this.gestureRecognizers,
  });

  /// Initial session configuration (measurement mode, plane snapping,
  /// etc). Changing this after creation restarts the AR session with the
  /// new configuration.
  final ArMeasureConfig config;

  /// Called once the native view (and its [ArMeasureController]) is ready.
  final ValueChanged<ArMeasureController>? onControllerCreated;

  /// Optional gesture recognizers to forward to the platform view, for host
  /// apps that want raw tap-to-place-anchor behavior (via
  /// [ArMeasureController.placeAnchor] with explicit coordinates) instead
  /// of the recommended reticle-plus-button flow. Left empty by default,
  /// which lets ordinary Flutter widgets stacked above this view (e.g. a
  /// capture button) receive touches normally.
  final Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers;

  /// Whether this device can host an [ArMeasureView], i.e. whether ARKit
  /// (iOS) or ARCore (Android) is available and supported. Equivalent to
  /// `ArMeasure.isSupported()`.
  static Future<bool> isSupported() => ArMeasurePlatform.instance.isSupported();

  @override
  State<ArMeasureView> createState() => _ArMeasureViewState();
}

class _ArMeasureViewState extends State<ArMeasureView> with WidgetsBindingObserver {
  ArMeasureController? _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(covariant ArMeasureView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controller = _controller;
    if (controller != null && !identical(oldWidget.config, widget.config)) {
      controller.startSession(widget.config);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null) return;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      controller.pauseSession();
    } else if (state == AppLifecycleState.resumed) {
      controller.resumeSession();
    }
  }

  void _onPlatformViewCreated(int id) {
    final controller = ArMeasureController.forViewId(id);
    _controller = controller;
    controller.startSession(widget.config);
    widget.onControllerCreated?.call(controller);
  }

  @override
  Widget build(BuildContext context) {
    final creationParams = widget.config.toWire();

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return AndroidView(
          viewType: _viewType,
          onPlatformViewCreated: _onPlatformViewCreated,
          creationParams: creationParams,
          creationParamsCodec: const StandardMessageCodec(),
          gestureRecognizers: widget.gestureRecognizers,
        );
      case TargetPlatform.iOS:
        return UiKitView(
          viewType: _viewType,
          onPlatformViewCreated: _onPlatformViewCreated,
          creationParams: creationParams,
          creationParamsCodec: const StandardMessageCodec(),
          gestureRecognizers: widget.gestureRecognizers,
        );
      default:
        return ColoredBox(
          color: Colors.black,
          child: Center(
            child: Text(
              'ar_measure is not supported on $defaultTargetPlatform',
              style: const TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
          ),
        );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }
}
