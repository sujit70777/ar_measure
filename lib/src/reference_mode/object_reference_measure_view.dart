import 'package:flutter/material.dart';

import '../models/measurement_unit.dart';
import '../util/unit_formatter.dart';
// ignore: unused_import
import '../view/ar_measure_view.dart' show ArMeasureView;
import 'object_reference_calibrator.dart';

enum _Phase { calibrating, measuring }

/// A gesture + drawing overlay that turns any camera preview widget into a
/// non-AR "object-scale reference" measuring tool, for devices that fail
/// [ArMeasureView.isSupported].
///
/// This widget does not open the camera itself — wrap it around whatever
/// live camera preview widget the host app already uses (e.g. from the
/// `camera` package), so `ar_measure` doesn't force a second camera
/// dependency on apps that already manage their own:
///
/// ```dart
/// ObjectReferenceMeasureView(
///   calibrator: ObjectReferenceCalibrator(referenceObject: ReferenceObject.creditCard),
///   child: CameraPreview(myCameraController),
/// )
/// ```
///
/// The user first taps the two ends of the reference object's known edge,
/// then taps the two ends of the object they want to measure.
class ObjectReferenceMeasureView extends StatefulWidget {
  const ObjectReferenceMeasureView({
    super.key,
    required this.child,
    required this.calibrator,
    this.unit = MeasurementUnit.metric,
    this.precision = 2,
    this.onMeasured,
  });

  /// The live camera preview to overlay.
  final Widget child;

  /// The calibrator instance driving this view's math. Recreate with a new
  /// [ObjectReferenceCalibrator] to change the reference object.
  final ObjectReferenceCalibrator calibrator;

  /// Unit system used for the live readout.
  final MeasurementUnit unit;

  /// Decimal precision used for the live readout.
  final int precision;

  /// Called with the measured distance, in meters, each time the user
  /// completes a measurement tap pair.
  final ValueChanged<double>? onMeasured;

  @override
  State<ObjectReferenceMeasureView> createState() => _ObjectReferenceMeasureViewState();
}

class _ObjectReferenceMeasureViewState extends State<ObjectReferenceMeasureView> {
  final List<Offset> _points = [];
  late _Phase _phase;
  double? _lastResultMeters;

  @override
  void initState() {
    super.initState();
    _phase = widget.calibrator.isCalibrated ? _Phase.measuring : _Phase.calibrating;
  }

  void _handleTapDown(TapDownDetails details) {
    setState(() {
      _points.add(details.localPosition);
      if (_points.length == 2) {
        if (_phase == _Phase.calibrating) {
          widget.calibrator.calibrate(referenceStart: _points[0], referenceEnd: _points[1]);
          _phase = _Phase.measuring;
        } else {
          _lastResultMeters = widget.calibrator.measureMeters(_points[0], _points[1]);
          widget.onMeasured?.call(_lastResultMeters!);
        }
        _points.clear();
      }
    });
  }

  void _recalibrate() {
    setState(() {
      widget.calibrator.reset();
      _phase = _Phase.calibrating;
      _points.clear();
      _lastResultMeters = null;
    });
  }

  void _measureAgain() {
    setState(() {
      _points.clear();
    });
  }

  String get _instruction {
    if (_phase == _Phase.calibrating) {
      return _points.isEmpty
          ? 'Place a ${widget.calibrator.referenceObject.name.toLowerCase()} in frame, '
                'then tap both ends of its known edge'
          : 'Tap the other end of the reference edge';
    }
    return _points.isEmpty
        ? 'Tap both ends of the object you want to measure'
        : 'Tap the other end of the object';
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        GestureDetector(behavior: HitTestBehavior.opaque, onTapDown: _handleTapDown),
        IgnorePointer(
          child: CustomPaint(painter: _MarkerPainter(points: _points, phase: _phase)),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: _Banner(text: _instruction),
            ),
          ),
        ),
        if (_lastResultMeters != null)
          Positioned(
            left: 0,
            right: 0,
            bottom: 88,
            child: Center(
              child: _Banner(
                text: UnitFormatter.formatDistance(
                  _lastResultMeters!,
                  unit: widget.unit,
                  precision: widget.precision,
                ),
                emphasize: true,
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
                TextButton(
                  onPressed: _recalibrate,
                  child: const Text('Recalibrate', style: TextStyle(color: Colors.white)),
                ),
                const SizedBox(width: 16),
                if (_phase == _Phase.measuring)
                  TextButton(
                    onPressed: _measureAgain,
                    child: const Text('Measure again', style: TextStyle(color: Colors.white)),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text, this.emphasize = false});

  final String text;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: emphasize ? 20 : 13,
            fontWeight: emphasize ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _MarkerPainter extends CustomPainter {
  _MarkerPainter({required this.points, required this.phase});

  final List<Offset> points;
  final _Phase phase;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final color = phase == _Phase.calibrating ? Colors.amber : Colors.greenAccent;
    final dotPaint = Paint()..color = color;
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2;

    for (final point in points) {
      canvas.drawCircle(point, 6, dotPaint);
    }
    if (points.length == 2) {
      canvas.drawLine(points[0], points[1], linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MarkerPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.phase != phase;
}
