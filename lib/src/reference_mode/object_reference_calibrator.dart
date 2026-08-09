import 'dart:ui';

/// A real-world object of known size, used to calibrate
/// [ObjectReferenceCalibrator] on devices without ARCore/ARKit support.
class ReferenceObject {
  const ReferenceObject(this.name, this.widthMillimeters);

  /// Human-readable label for pickers/menus.
  final String name;

  /// The object's known real-world width, in millimeters.
  final double widthMillimeters;

  /// A standard ID-1 format card (credit card, driver's license), 85.60mm
  /// wide per ISO/IEC 7810.
  static const creditCard = ReferenceObject('Credit / ID card', 85.60);

  /// A4 paper, measured across its short edge.
  static const a4PaperWidth = ReferenceObject('A4 paper (width)', 210.0);

  /// US Letter paper, measured across its short edge.
  static const usLetterWidth = ReferenceObject('US Letter (width)', 215.9);
}

/// A monocular, non-AR distance estimator: calibrate against a
/// known-size reference object held in frame, then measure other objects
/// by tapping their endpoints on screen.
///
/// This is the fallback measurement mode for devices that fail
/// [ArMeasureView.isSupported] (e.g. Android devices without Google Play
/// Services for AR). It trades accuracy for reach — it works on every
/// device with a camera — and assumes the reference object and the
/// measured object are roughly the same distance from the camera (i.e.
/// both lying flat on the same plane, like a desk or floor). Results
/// degrade the more those distances differ, since this mode has no depth
/// information and just scales 2D pixel distance linearly.
class ObjectReferenceCalibrator {
  ObjectReferenceCalibrator({required this.referenceObject});

  /// The known-size object the user placed in frame to calibrate against.
  final ReferenceObject referenceObject;

  double? _pixelsPerMillimeter;

  /// Whether [calibrate] has been called successfully.
  bool get isCalibrated => _pixelsPerMillimeter != null;

  /// The current scale factor, in screen pixels per millimeter, or null if
  /// not yet calibrated.
  double? get pixelsPerMillimeter => _pixelsPerMillimeter;

  /// Calibrates the scale factor from two screen points ([referenceStart],
  /// [referenceEnd]) marking the known-width edge of [referenceObject] as
  /// it appears in the camera preview.
  void calibrate({required Offset referenceStart, required Offset referenceEnd}) {
    final pixelDistance = (referenceEnd - referenceStart).distance;
    if (pixelDistance <= 0) {
      throw ArgumentError('Reference points must not be identical.');
    }
    _pixelsPerMillimeter = pixelDistance / referenceObject.widthMillimeters;
  }

  /// Measures the real-world distance (in millimeters) between two screen
  /// points, using the scale factor from [calibrate].
  ///
  /// Throws a [StateError] if [calibrate] hasn't been called yet.
  double measureMillimeters(Offset a, Offset b) {
    final scale = _pixelsPerMillimeter;
    if (scale == null) {
      throw StateError('ObjectReferenceCalibrator.calibrate() must be called first.');
    }
    return (b - a).distance / scale;
  }

  /// Convenience wrapper around [measureMillimeters] returning meters.
  double measureMeters(Offset a, Offset b) => measureMillimeters(a, b) / 1000;

  /// Clears calibration so [calibrate] must be called again before further
  /// measurements.
  void reset() => _pixelsPerMillimeter = null;
}
