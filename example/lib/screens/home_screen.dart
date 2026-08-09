import 'package:ar_measure/ar_measure.dart';
import 'package:flutter/material.dart';

import 'ar_measure_screen.dart';
import 'object_reference_screen.dart';
import 'room_scan_screen.dart';

/// Landing screen: checks device AR capability once, then routes to either
/// the ARKit/ARCore-backed demos or the always-available object-scale
/// fallback demo.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool? _arSupported;

  @override
  void initState() {
    super.initState();
    ArMeasure.isSupported().then((supported) {
      if (mounted) setState(() => _arSupported = supported);
    });
  }

  @override
  Widget build(BuildContext context) {
    final arSupported = _arSupported;
    return Scaffold(
      appBar: AppBar(title: const Text('ar_measure example')),
      body: Center(
        child: arSupported == null
            ? const CircularProgressIndicator()
            : ListView(
                padding: const EdgeInsets.all(24),
                shrinkWrap: true,
                children: [
                  Icon(
                    arSupported ? Icons.view_in_ar : Icons.view_in_ar_outlined,
                    size: 48,
                    color: arSupported ? Colors.teal : Colors.grey,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    arSupported
                        ? 'ARKit / ARCore is available on this device.'
                        : 'No AR support detected on this device — try the '
                              'object-scale fallback below.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  FilledButton.icon(
                    onPressed: arSupported
                        ? () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ArMeasureScreen(mode: MeasurementMode.line),
                            ),
                          )
                        : null,
                    icon: const Icon(Icons.straighten),
                    label: const Text('Line measurement'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: arSupported
                        ? () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ArMeasureScreen(mode: MeasurementMode.polygon),
                            ),
                          )
                        : null,
                    icon: const Icon(Icons.crop_free),
                    label: const Text('Polygon / area measurement'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: arSupported
                        ? () => Navigator.of(
                            context,
                          ).push(MaterialPageRoute(builder: (_) => const RoomScanScreen()))
                        : null,
                    icon: const Icon(Icons.home_work_outlined),
                    label: const Text('Room scan (stretch feature)'),
                  ),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(
                      context,
                    ).push(MaterialPageRoute(builder: (_) => const ObjectReferenceScreen())),
                    icon: const Icon(Icons.credit_card),
                    label: const Text('Object-scale fallback (works everywhere)'),
                  ),
                ],
              ),
      ),
    );
  }
}
