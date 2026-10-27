import 'package:flutter/material.dart';

import 'rating_stars.dart';

void main() => runApp(const MaterialApp(home: RatingDemo()));

class RatingDemo extends StatefulWidget {
  const RatingDemo({super.key});

  @override
  State<RatingDemo> createState() => _RatingDemoState();
}

class _RatingDemoState extends State<RatingDemo> {
  int _value = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('RatingStars')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RatingStars(value: _value, onChanged: (v) => setState(() => _value = v)),
            const SizedBox(height: 16),
            Text('Rating: $_value / 5'),
          ],
        ),
      ),
    );
  }
}
