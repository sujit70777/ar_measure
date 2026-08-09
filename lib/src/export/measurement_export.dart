import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../view/ar_measure_controller.dart';

/// Bakes a "measured" photo: the native AR scene snapshot (camera feed
/// composited with the native 3D anchor markers/line — see
/// [ArMeasureController.captureFrame]) with an optional Dart-drawn caption
/// on top, so host apps can save/share a photo that documents a
/// measurement (contractor quotes, moving estimates, real-estate listings,
/// etc.).
abstract final class MeasurementExport {
  /// Captures the current AR scene from [controller] and returns
  /// PNG-encoded bytes with [caption] drawn as a bottom banner.
  ///
  /// Pass a custom [drawOverlay] instead of / in addition to [caption] to
  /// draw arbitrary Dart graphics (e.g. a logo, a QR code, a full
  /// measurement summary table) onto the captured frame; it receives a
  /// [Canvas] and the pixel [Size] of the captured image.
  static Future<Uint8List> captureAnnotatedPhoto({
    required ArMeasureController controller,
    String? caption,
    void Function(Canvas canvas, Size imageSize)? drawOverlay,
  }) async {
    final sceneBytes = await controller.captureFrame();
    final codec = await ui.instantiateImageCodec(sceneBytes);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final imageSize = Size(image.width.toDouble(), image.height.toDouble());

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawImage(image, Offset.zero, Paint());

    if (caption != null && caption.isNotEmpty) {
      _drawCaption(canvas, imageSize, caption);
    }
    drawOverlay?.call(canvas, imageSize);

    final picture = recorder.endRecording();
    final composited = await picture.toImage(image.width, image.height);
    final byteData = await composited.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    composited.dispose();
    if (byteData == null) {
      throw StateError('Failed to encode composited measurement photo.');
    }
    return byteData.buffer.asUint8List();
  }

  /// Convenience wrapper around [captureAnnotatedPhoto] that writes the
  /// result to [file] and returns it.
  static Future<File> saveAnnotatedPhoto({
    required ArMeasureController controller,
    required File file,
    String? caption,
    void Function(Canvas canvas, Size imageSize)? drawOverlay,
  }) async {
    final bytes = await captureAnnotatedPhoto(
      controller: controller,
      caption: caption,
      drawOverlay: drawOverlay,
    );
    return file.writeAsBytes(bytes, flush: true);
  }

  static void _drawCaption(Canvas canvas, Size imageSize, String caption) {
    final bannerHeight = imageSize.height * 0.12;
    final bannerRect = Rect.fromLTWH(
      0,
      imageSize.height - bannerHeight,
      imageSize.width,
      bannerHeight,
    );
    canvas.drawRect(bannerRect, Paint()..color = const Color(0xB2000000));

    final fontSize = bannerHeight * 0.4;
    final textPainter = TextPainter(
      text: TextSpan(
        text: caption,
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: imageSize.width * 0.9);

    textPainter.paint(
      canvas,
      Offset(
        (imageSize.width - textPainter.width) / 2,
        bannerRect.top + (bannerHeight - textPainter.height) / 2,
      ),
    );
  }
}
