import 'package:flutter/material.dart';

import '../models/anchor_point.dart';
import '../models/ar_measure_config.dart';
import '../models/ar_tracking_state.dart';
import '../models/line_measurement.dart';
import '../models/measurement_mode.dart';
import '../models/polygon_measurement.dart';
import '../models/reticle_update.dart';
import '../view/ar_measure_controller.dart';

/// A ready-to-use overlay for [ArMeasureView]: a center reticle, a live
/// distance/area readout, a tracking-quality banner, and capture/undo/reset
/// controls.
///
/// This is intentionally an ordinary Flutter widget stacked over the native
/// camera view (not baked into the native layer) so host apps can restyle
/// it freely, or ignore it entirely and build their own UI from
/// [controller]'s streams ([ArMeasureController.anchors],
/// [ArMeasureController.reticleUpdates], [ArMeasureController.trackingState]).
class ArMeasureOverlay extends StatelessWidget {
  const ArMeasureOverlay({
    super.key,
    required this.controller,
    required this.config,
    this.onAnchorPlaced,
    this.reticleSize = 28,
  });

  /// The controller for the [ArMeasureView] this overlay is stacked on.
  final ArMeasureController controller;

  /// The active session configuration; used to know whether to show a
  /// line or polygon readout and which units to format with.
  final ArMeasureConfig config;

  /// Called after a tap on the capture button successfully places an
  /// anchor (or is ignored if the reticle had no surface to hit-test
  /// against).
  final ValueChanged<AnchorPoint?>? onAnchorPlaced;

  /// Diameter of the reticle crosshair, in logical pixels.
  final double reticleSize;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: StreamBuilder<ReticleUpdate>(
              stream: controller.reticleUpdates,
              builder: (context, snapshot) {
                final reticle = snapshot.data;
                return Center(
                  child: _Reticle(size: reticleSize, active: reticle?.canPlaceAnchor ?? false),
                );
              },
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            child: StreamBuilder<ArTrackingState>(
              stream: controller.trackingState,
              initialData: controller.lastTrackingState,
              builder: (context, snapshot) {
                final message = _guidanceFor(snapshot.data ?? ArTrackingState.notAvailable);
                if (message == null) return const SizedBox.shrink();
                return _TrackingBanner(message: message);
              },
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 96,
          child: Center(
            child: StreamBuilder<List<AnchorPoint>>(
              stream: controller.anchors,
              initialData: controller.currentAnchors,
              builder: (context, snapshot) {
                final anchors = snapshot.data ?? const <AnchorPoint>[];
                final label = _readoutFor(anchors);
                if (label == null) return const SizedBox.shrink();
                return _ReadoutCard(text: label);
              },
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 24,
          child: SafeArea(
            top: false,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _RoundButton(
                  icon: Icons.refresh,
                  tooltip: 'Reset',
                  onPressed: controller.reset,
                ),
                const SizedBox(width: 24),
                _CaptureButton(
                  onPressed: () async {
                    final anchor = await controller.placeAnchor();
                    onAnchorPlaced?.call(anchor);
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String? _guidanceFor(ArTrackingState state) {
    switch (state) {
      case ArTrackingState.notAvailable:
        return 'Point your camera at a textured surface to start tracking';
      case ArTrackingState.limited:
        return 'Move your device slowly to improve tracking';
      case ArTrackingState.normal:
        return null;
    }
  }

  String? _readoutFor(List<AnchorPoint> anchors) {
    if (config.mode == MeasurementMode.line) {
      if (anchors.length < 2) return null;
      final line = LineMeasurement(start: anchors[anchors.length - 2], end: anchors.last);
      return line.formatted(unit: config.unit, precision: config.precision);
    }
    if (anchors.length < 3) return null;
    final polygon = PolygonMeasurement(points: anchors);
    return '${polygon.formattedArea(unit: config.unit, precision: config.precision)}  '
        '(${polygon.formattedPerimeter(unit: config.unit, precision: config.precision)} perimeter)';
  }
}

class _Reticle extends StatelessWidget {
  const _Reticle({required this.size, required this.active});

  final double size;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? Colors.greenAccent : Colors.white70;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
      ),
      child: Center(
        child: Container(
          width: 4,
          height: 4,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

class _TrackingBanner extends StatelessWidget {
  const _TrackingBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          message,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _ReadoutCard extends StatelessWidget {
  const _ReadoutCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final Future<void> Function() onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.5),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Icon(icon, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _CaptureButton extends StatelessWidget {
  const _CaptureButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
        ),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: DecoratedBox(
            decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }
}
