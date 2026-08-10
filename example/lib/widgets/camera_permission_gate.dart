import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// Requests the CAMERA runtime permission before showing [child].
///
/// `ar_measure` starts its ARCore/ARKit session as soon as its native view
/// is created and does not request the runtime CAMERA permission itself —
/// that's left to the host app. Every screen that renders [ArMeasureView]
/// (or anything else that needs the camera) should wrap it in this gate.
class CameraPermissionGate extends StatefulWidget {
  const CameraPermissionGate({super.key, required this.child});

  final Widget child;

  @override
  State<CameraPermissionGate> createState() => _CameraPermissionGateState();
}

class _CameraPermissionGateState extends State<CameraPermissionGate> {
  PermissionStatus? _status;

  @override
  void initState() {
    super.initState();
    _requestPermission();
  }

  Future<void> _requestPermission() async {
    final status = await Permission.camera.request();
    if (mounted) setState(() => _status = status);
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    if (status == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (status.isGranted) {
      return widget.child;
    }
    return _PermissionDenied(
      permanentlyDenied: status.isPermanentlyDenied,
      onRetry: _requestPermission,
    );
  }
}

class _PermissionDenied extends StatelessWidget {
  const _PermissionDenied({required this.permanentlyDenied, required this.onRetry});

  final bool permanentlyDenied;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.no_photography_outlined, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(
              permanentlyDenied
                  ? 'Camera access was denied. Enable it in system settings to use AR measurement.'
                  : 'Camera access is required for AR measurement.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: permanentlyDenied ? openAppSettings : onRetry,
              child: Text(permanentlyDenied ? 'Open settings' : 'Grant camera access'),
            ),
          ],
        ),
      ),
    );
  }
}
