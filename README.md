# ar_measure

[![pub package](https://img.shields.io/badge/pub-v0.1.0-blue)](https://pub.dev/packages/ar_measure)

Cross-platform AR "quick measure" for Flutter. Point the camera, tap to place
anchors, and read live real-world distances and areas — like Apple's Measure
app, but embeddable in any Flutter app. Wraps **ARKit** on iOS and **ARCore**
on Android behind a single `ArMeasureView` widget, with a Flutter-side overlay
so the UI is fully customizable, plus a non-AR fallback for devices without
ARCore support.

|                     | Status |
| ------------------- | ------ |
| Line (point-to-point) measurement | ✅ |
| Polygon / area measurement | ✅ |
| `ArMeasureView.isSupported()` capability check + fallback UX | ✅ |
| Unit system (metric/imperial) + precision configuration | ✅ |
| AR-anchored measurement photo export | ✅ |
| Object-scale reference mode (no ARCore/ARKit required) | ✅ |
| Room scan → floor plan (stretch) | ✅ |

## How it works

- **Native layer** (Swift/ARKit, Kotlin/ARCore) owns the camera session,
  plane/feature-point tracking, and hit-testing. It renders the camera
  passthrough plus small 3D dot/line markers at placed anchors directly in
  the AR scene — see *Architecture notes* below for why.
- **`ArMeasureView`** hosts that native session as a `PlatformView`.
- **`ArMeasureController`** talks to the native layer over a per-view
  method/event channel pair: starting the session, placing anchors, and
  streaming tracking state + a live reticle raycast back into Dart.
- **Measurement math** (distance, polygon area/perimeter) is pure Dart
  (`Geometry`), computed from the raw world-space anchor positions the
  native layer reports. This guarantees iOS and Android report identical
  numbers for the same anchors, and makes the math unit-testable without any
  AR hardware — see `test/geometry_test.dart`.
- **`ArMeasureOverlay`** is an ordinary Flutter widget stacked on top: the
  reticle, live distance/area readout, tracking-quality banner, and
  capture/reset buttons. Ignore it and build your own UI from
  `ArMeasureController`'s streams if you want full control.

### Architecture note: why anchor markers render natively

The task this package solves — "draw a marker exactly where I tapped in 3D
space" — needs the camera's per-frame view/projection matrices to turn a 3D
world position into a 2D screen position. Rather than re-deriving ARKit's/
ARCore's camera math in Dart (and risking it drifting out of sync frame to
frame), the small dot markers and connecting line/polygon are rendered as
native scene content (`SCNNode`s on iOS, a tiny GLES point/line renderer on
Android). This also means `MeasurementExport`/`captureFrame()` can snapshot
the *already-composited* scene (`ARSCNView.snapshot()` on iOS, an
`glReadPixels` readback on Android) with correct markers baked in, with no
projection math in Dart at all. The live numeric readout, reticle, and all
controls stay in Dart, per the original design goal of a fully customizable
UI.

## Getting started

### Android

- Minimum `minSdkVersion` 24 (ARCore's requirement).
- The plugin's manifest already declares the `CAMERA` permission and marks
  ARCore as optional (`android:value="optional"`) so your app installs on
  devices without Play Services for AR. Add
  `<uses-feature android:name="android.hardware.camera.ar" android:required="false"/>`
  overrides in your own manifest only if you need different behavior.
- **This package does not request the camera permission at runtime for
  you.** Request `Manifest.permission.CAMERA` (e.g. with the
  [`permission_handler`](https://pub.dev/packages/permission_handler)
  package) before showing `ArMeasureView`.

### iOS

- Minimum iOS 13.0.
- Add a camera usage description to your app's `Info.plist` (required by
  Apple for any camera access, not something this plugin can inject for
  you):

  ```xml
  <key>NSCameraUsageDescription</key>
  <string>This app uses the camera to measure real-world objects with AR.</string>
  ```

## Usage

### Check device support first

```dart
final supported = await ArMeasure.isSupported();
if (!supported) {
  // Show ObjectReferenceMeasureView (see below) or a manual-entry UI.
}
```

### Line measurement

```dart
ArMeasureController? controller;

Stack(
  children: [
    ArMeasureView(
      config: const ArMeasureConfig(mode: MeasurementMode.line, unit: MeasurementUnit.metric),
      onControllerCreated: (c) => controller = c,
    ),
    if (controller != null)
      ArMeasureOverlay(controller: controller!, config: const ArMeasureConfig()),
  ],
)
```

That's the whole UI: `ArMeasureOverlay` shows the reticle, a shutter-style
capture button (places an anchor wherever the reticle is pointing), a reset
button, and the live distance/area readout.

### Polygon / area measurement

Just change the mode — `ArMeasureOverlay` switches its readout to
area + perimeter automatically once 3+ anchors are placed:

```dart
const ArMeasureConfig(mode: MeasurementMode.polygon)
```

### Reading measurements yourself

```dart
controller.anchors.listen((anchors) {
  if (anchors.length >= 2) {
    final line = LineMeasurement(start: anchors[anchors.length - 2], end: anchors.last);
    print(line.formatted(unit: MeasurementUnit.imperial));
  }
});
```

### Exporting an annotated photo

```dart
final bytes = await MeasurementExport.captureAnnotatedPhoto(
  controller: controller,
  caption: '2.4 m',
);
await File('${dir.path}/measurement.png').writeAsBytes(bytes);
```

### Object-scale reference fallback (no ARCore/ARKit needed)

Wrap any camera preview widget you already have (this package doesn't force
a `camera` dependency on you):

```dart
ObjectReferenceMeasureView(
  calibrator: ObjectReferenceCalibrator(referenceObject: ReferenceObject.creditCard),
  child: CameraPreview(myCameraController),
)
```

The user taps both ends of the reference object (a credit card by default),
then taps both ends of whatever they want to measure. See
`ObjectReferenceCalibrator`'s doc comment for its accuracy caveats — it's a
monocular, single-plane approximation, not true AR.

### Room scan (stretch feature)

```dart
final roomScan = RoomScanController(controller);
await roomScan.addCorner(); // repeat per wall corner
final result = roomScan.finish(); // RoomScanResult: walls, perimeter, floor area

CustomPaint(painter: FloorPlanPainter(result: result));
```

See `example/lib/screens/` for a full, runnable demo of every feature above,
including unit toggling and export.

## Limitations

- Requires a `PlatformView`-capable Flutter engine (any current Flutter
  version). Hybrid composition is used on both platforms for correct camera
  texture rendering.
- ARCore's own device support is fragmented; always gate `ArMeasureView`
  behind `ArMeasure.isSupported()`.
- `ObjectReferenceMeasureView`'s accuracy degrades the more the reference
  object and the measured object differ in distance from the camera — it has
  no depth information, unlike the AR path.
- This package was authored and reviewed without access to Xcode, the
  Android SDK, or physical AR hardware in the development environment. The
  Dart layer is unit-tested (`flutter test`), but the native Swift/Kotlin
  code has not been compiled or run on-device. Please run
  `flutter analyze`, `flutter test`, and test on real iOS/Android AR
  hardware before publishing or shipping.

## Contributing

Issues and PRs welcome at the repository linked in `pubspec.yaml`.
