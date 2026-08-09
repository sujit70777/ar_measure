import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Shows the PNG bytes produced by `MeasurementExport.captureAnnotatedPhoto`.
///
/// A real app would offer to save this to the gallery or share it (e.g. via
/// the `share_plus` or `gal` packages); this example just previews it to
/// keep the plugin's own dependency footprint minimal.
class ExportPreviewScreen extends StatelessWidget {
  const ExportPreviewScreen({super.key, required this.imageBytes});

  final Uint8List imageBytes;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Exported measurement photo')),
      body: Center(child: InteractiveViewer(child: Image.memory(imageBytes))),
    );
  }
}
