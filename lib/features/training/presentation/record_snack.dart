import 'package:flutter/material.dart';

import '../domain/training_summary.dart';

/// "🏆 Nuovo record! Peso massimo 82.5 kg (prima 80)", con l'icona che
/// compare con una breve animazione (scala + dissolvenza, 600 ms).
class RecordSnack extends StatelessWidget {
  final RecordBroken record;
  const RecordSnack({super.key, required this.record});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 600),
        curve: Curves.elasticOut,
        builder: (context, v, child) =>
            Opacity(opacity: v.clamp(0, 1), child: Transform.scale(scale: 0.4 + 0.6 * v, child: child)),
        child: const Text('🏆', style: TextStyle(fontSize: 24)),
      ),
      const SizedBox(width: 12),
      Expanded(child: Text('Nuovo record! ${record.message}')),
    ]);
  }
}
