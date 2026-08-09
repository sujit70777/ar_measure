import 'dart:ui';

import 'package:ar_measure/ar_measure.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('calibrate then measure returns a proportional distance', () {
    final calibrator = ObjectReferenceCalibrator(referenceObject: ReferenceObject.creditCard);
    expect(calibrator.isCalibrated, false);

    // The 85.60mm credit card spans 200 screen px in this scenario.
    calibrator.calibrate(referenceStart: const Offset(0, 0), referenceEnd: const Offset(200, 0));
    expect(calibrator.isCalibrated, true);

    // An object spanning 400px is twice as many pixels as the card, so it
    // should measure to twice the card's real-world width.
    final mm = calibrator.measureMillimeters(const Offset(0, 100), const Offset(400, 100));
    expect(mm, closeTo(ReferenceObject.creditCard.widthMillimeters * 2, 0.01));
  });

  test('measuring before calibration throws', () {
    final calibrator = ObjectReferenceCalibrator(referenceObject: ReferenceObject.creditCard);
    expect(() => calibrator.measureMeters(Offset.zero, const Offset(1, 1)), throwsStateError);
  });

  test('calibrating with identical points throws', () {
    final calibrator = ObjectReferenceCalibrator(referenceObject: ReferenceObject.creditCard);
    expect(
      () =>
          calibrator.calibrate(referenceStart: const Offset(5, 5), referenceEnd: const Offset(5, 5)),
      throwsArgumentError,
    );
  });

  test('reset clears calibration', () {
    final calibrator = ObjectReferenceCalibrator(referenceObject: ReferenceObject.creditCard);
    calibrator.calibrate(referenceStart: Offset.zero, referenceEnd: const Offset(100, 0));
    calibrator.reset();
    expect(calibrator.isCalibrated, false);
  });
}
