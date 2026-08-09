# ar_measure_example

Demonstrates every feature of the `ar_measure` plugin: line measurement,
polygon/area measurement, room scanning, AR-anchored photo export, and the
non-AR object-scale fallback. See `lib/screens/` for one screen per feature.

## Running this example

This repository was authored without a local Flutter/Xcode/Android SDK
install, so the native `android/` and `ios/` *runner* projects for this
example app are not checked in yet (the plugin's own `android/` and `ios/`
implementation folders one level up *are* checked in). Generate them first:

```sh
cd example
flutter create --platforms=android,ios .
```

Then add the Android/iOS setup described in the root `README.md`
(camera permission handling, `NSCameraUsageDescription`, etc.) before
running on a device with `flutter run`.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
