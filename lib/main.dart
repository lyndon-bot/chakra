import 'package:flutter/material.dart';

void main() {
  runApp(const ZenMonkeyApp());
}

class ZenMonkeyApp extends StatelessWidget {
  const ZenMonkeyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zen Monkey',
      home: Scaffold(
        appBar: AppBar(title: const Text('Zen Monkey')),
        body: const Center(
          child: Text('Zen Monkey Wellness Simulator'),
        ),
      ),
    );
  }
}
