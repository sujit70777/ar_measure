import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' show Vector2;

import '../models/measurement_unit.dart';
import '../util/unit_formatter.dart';
import 'room_scan_result.dart';

/// A simple, dependency-free top-down floor plan renderer for a
/// [RoomScanResult].
///
/// Auto-scales and centers the outline to fit the paint area, and labels
/// each wall with its formatted length. Intended as a solid default for
/// the "Room Scan" stretch feature — host apps that need CAD-grade floor
/// plans should render [RoomScanResult.floorPlanPoints] themselves.
class FloorPlanPainter extends CustomPainter {
  FloorPlanPainter({
    required this.result,
    this.unit = MeasurementUnit.metric,
    this.precision = 2,
    this.strokeColor = Colors.black,
    this.fillColor = const Color(0x1A2196F3),
    this.labelStyle = const TextStyle(color: Colors.black, fontSize: 11),
    this.padding = 24,
  });

  final RoomScanResult result;
  final MeasurementUnit unit;
  final int precision;
  final Color strokeColor;
  final Color fillColor;
  final TextStyle labelStyle;
  final double padding;

  @override
  void paint(Canvas canvas, Size size) {
    final points = result.floorPlanPoints;
    if (points.length < 2) return;

    final drawArea = Rect.fromLTWH(
      padding,
      padding,
      size.width - padding * 2,
      size.height - padding * 2,
    );
    if (drawArea.width <= 0 || drawArea.height <= 0) return;

    final minX = points.map((p) => p.x).reduce((a, b) => a < b ? a : b);
    final maxX = points.map((p) => p.x).reduce((a, b) => a > b ? a : b);
    final minY = points.map((p) => p.y).reduce((a, b) => a < b ? a : b);
    final maxY = points.map((p) => p.y).reduce((a, b) => a > b ? a : b);
    final spanX = (maxX - minX).clamp(0.001, double.infinity);
    final spanY = (maxY - minY).clamp(0.001, double.infinity);
    final scale = (drawArea.width / spanX < drawArea.height / spanY)
        ? drawArea.width / spanX
        : drawArea.height / spanY;

    Offset toCanvas(Vector2 p) {
      final x = drawArea.left + (p.x - minX) * scale;
      final y = drawArea.top + (p.y - minY) * scale;
      return Offset(x, y);
    }

    final path = Path()..addPolygon(points.map(toCanvas).toList(growable: false), result.closed);

    if (result.closed) {
      canvas.drawPath(path, Paint()..color = fillColor);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    for (final corner in points.map(toCanvas)) {
      canvas.drawCircle(corner, 3, Paint()..color = strokeColor);
    }

    final walls = result.walls;
    for (var i = 0; i < walls.length; i++) {
      final start = toCanvas(points[i]);
      final end = toCanvas(points[(i + 1) % points.length]);
      final mid = Offset((start.dx + end.dx) / 2, (start.dy + end.dy) / 2);
      final label = UnitFormatter.formatDistance(
        walls[i].distanceMeters,
        unit: unit,
        precision: precision,
      );
      final painter = TextPainter(
        text: TextSpan(text: label, style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, mid - Offset(painter.width / 2, painter.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant FloorPlanPainter oldDelegate) =>
      oldDelegate.result != result || oldDelegate.unit != unit;
}
