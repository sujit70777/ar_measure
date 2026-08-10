import 'package:ar_measure/ar_measure.dart';
import 'package:flutter/material.dart';

import '../widgets/camera_permission_gate.dart';

/// Walk the perimeter of a room, tapping each corner in turn, then close
/// the loop to see wall lengths, total perimeter, floor area, and a simple
/// 2D floor plan — the "Room Scan" stretch feature described in the
/// package README.
class RoomScanScreen extends StatefulWidget {
  const RoomScanScreen({super.key});

  @override
  State<RoomScanScreen> createState() => _RoomScanScreenState();
}

class _RoomScanScreenState extends State<RoomScanScreen> {
  static const _config = ArMeasureConfig(mode: MeasurementMode.polygon);

  ArMeasureController? _controller;
  RoomScanController? _roomScan;
  RoomScanResult? _result;

  @override
  Widget build(BuildContext context) {
    final roomScan = _roomScan;
    final result = _result;

    return Scaffold(
      appBar: AppBar(title: const Text('Room scan')),
      body: result != null
          ? _ResultView(result: result, onRestart: () => setState(() => _result = null))
          : CameraPermissionGate(
              child: Stack(
                children: [
                  ArMeasureView(
                    config: _config,
                    onControllerCreated: (controller) {
                      setState(() {
                        _controller = controller;
                        _roomScan = RoomScanController(controller);
                      });
                    },
                  ),
                  if (_controller != null) ArMeasureOverlay(controller: _controller!, config: _config),
                  if (roomScan != null)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: StreamBuilder<List<AnchorPoint>>(
                            stream: _controller!.anchors,
                            builder: (context, snapshot) {
                              final count = snapshot.data?.length ?? 0;
                              return Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  _Pill(text: '$count corner${count == 1 ? '' : 's'} placed'),
                                  Row(
                                    children: [
                                      TextButton(
                                        onPressed: count == 0 ? null : roomScan.undoLastCorner,
                                        child: const Text('Undo'),
                                      ),
                                      FilledButton(
                                        onPressed: count < 3
                                            ? null
                                            : () => setState(() => _result = roomScan.finish()),
                                        child: const Text('Finish'),
                                      ),
                                    ],
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: const TextStyle(color: Colors.white)),
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({required this.result, required this.onRestart});

  final RoomScanResult result;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            '${result.floorAreaSquareMeters.toStringAsFixed(2)} m²  '
            '(${result.totalPerimeterMeters.toStringAsFixed(2)} m perimeter)',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300)),
              child: CustomPaint(painter: FloorPlanPainter(result: result), child: const SizedBox.expand()),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: result.walls.length,
              itemBuilder: (context, index) {
                final wall = result.walls[index];
                return ListTile(
                  dense: true,
                  leading: Text('${index + 1}'),
                  title: Text(wall.formatted()),
                );
              },
            ),
          ),
          FilledButton(onPressed: onRestart, child: const Text('Scan again')),
        ],
      ),
    );
  }
}
