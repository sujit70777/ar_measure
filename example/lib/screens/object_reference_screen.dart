import 'package:ar_measure/ar_measure.dart';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

/// The non-AR fallback demo: wraps a plain `camera` package preview with
/// [ObjectReferenceMeasureView] so devices that fail
/// `ArMeasure.isSupported()` can still take rough measurements by
/// calibrating against a credit card (or other known-size object).
class ObjectReferenceScreen extends StatefulWidget {
  const ObjectReferenceScreen({super.key});

  @override
  State<ObjectReferenceScreen> createState() => _ObjectReferenceScreenState();
}

class _ObjectReferenceScreenState extends State<ObjectReferenceScreen> {
  CameraController? _cameraController;
  final _calibrator = ObjectReferenceCalibrator(referenceObject: ReferenceObject.creditCard);
  String? _error;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(back, ResolutionPreset.high, enableAudio: false);
      await controller.initialize();
      if (!mounted) return;
      setState(() => _cameraController = controller);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _cameraController;
    return Scaffold(
      appBar: AppBar(title: const Text('Object-scale fallback')),
      body: _error != null
          ? Center(child: Text('Camera error: $_error'))
          : controller == null || !controller.value.isInitialized
          ? const Center(child: CircularProgressIndicator())
          : ObjectReferenceMeasureView(
              calibrator: _calibrator,
              onMeasured: (meters) => debugPrint('Measured ${meters.toStringAsFixed(3)} m'),
              child: CameraPreview(controller),
            ),
    );
  }
}
