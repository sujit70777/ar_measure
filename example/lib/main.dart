import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() {
  runApp(const ArMeasureExampleApp());
}

class ArMeasureExampleApp extends StatelessWidget {
  const ArMeasureExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ar_measure example',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
