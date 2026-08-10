import 'package:ar_measure/ar_measure.dart';
import 'package:flutter/material.dart';

import '../widgets/camera_permission_gate.dart';
import 'export_preview_screen.dart';

/// Demonstrates the core [ArMeasureView] + [ArMeasureOverlay] flow for
/// either line or polygon measurement, plus unit toggling and the
/// AR-anchored photo export feature.
class ArMeasureScreen extends StatefulWidget {
  const ArMeasureScreen({super.key, required this.mode});

  final MeasurementMode mode;

  @override
  State<ArMeasureScreen> createState() => _ArMeasureScreenState();
}

class _ArMeasureScreenState extends State<ArMeasureScreen> {
  MeasurementUnit _unit = MeasurementUnit.metric;
  ArMeasureController? _controller;
  bool _exporting = false;

  ArMeasureConfig get _config => ArMeasureConfig(mode: widget.mode, unit: _unit);

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.mode == MeasurementMode.line ? 'Line measurement' : 'Polygon measurement',
        ),
        actions: [
          IconButton(
            tooltip: 'Toggle units (${_unit.name})',
            icon: const Icon(Icons.swap_horiz),
            onPressed: () => setState(() => _unit = _unit.toggled),
          ),
          IconButton(
            tooltip: 'Export measured photo',
            icon: _exporting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.ios_share),
            onPressed: controller == null || _exporting ? null : () => _export(controller),
          ),
        ],
      ),
      body: CameraPermissionGate(
        child: Stack(
          children: [
            ArMeasureView(
              config: _config,
              onControllerCreated: (created) => setState(() => _controller = created),
            ),
            if (controller != null) ArMeasureOverlay(controller: controller, config: _config),
          ],
        ),
      ),
    );
  }

  Future<void> _export(ArMeasureController controller) async {
    setState(() => _exporting = true);
    try {
      final anchors = controller.currentAnchors;
      var caption = 'ar_measure';
      if (widget.mode == MeasurementMode.line && anchors.length >= 2) {
        final line = LineMeasurement(start: anchors[anchors.length - 2], end: anchors.last);
        caption = line.formatted(unit: _unit);
      } else if (widget.mode == MeasurementMode.polygon && anchors.length >= 3) {
        final polygon = PolygonMeasurement(points: anchors);
        caption = polygon.formattedArea(unit: _unit);
      }

      final bytes = await MeasurementExport.captureAnnotatedPhoto(
        controller: controller,
        caption: caption,
      );
      if (!mounted) return;
      await Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => ExportPreviewScreen(imageBytes: bytes)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }
}
