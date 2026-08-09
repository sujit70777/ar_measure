## 0.1.0

Initial feature-complete release.

* Line (point-to-point) and polygon/area AR measurement via a single
  `ArMeasureView` widget, backed by ARKit on iOS and ARCore on Android.
* `ArMeasure.isSupported()` device capability check.
* Fully customizable Dart-side overlay (`ArMeasureOverlay`): reticle, live
  distance/area readout, tracking-quality banner, capture/reset controls.
* Unit system (metric/imperial) and precision configuration
  (`MeasurementUnit`, `UnitFormatter`).
* AR-anchored measurement photo export (`MeasurementExport`).
* Object-scale reference fallback mode for devices without ARCore/ARKit
  support (`ObjectReferenceCalibrator`, `ObjectReferenceMeasureView`).
* Room scan mode: chain line measurements into a closed floor plan
  (`RoomScanController`, `RoomScanResult`, `FloorPlanPainter`).
* Pure-Dart, unit-tested geometry (`Geometry`) so distance/area math is
  identical and testable across both platforms.
