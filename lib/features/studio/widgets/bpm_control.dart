import 'package:flutter/material.dart';
import 'package:stagemap/core/theme/app_theme.dart';

class BpmControl extends StatelessWidget {
  const BpmControl({
    super.key,
    required this.bpm,
    required this.onChanged,
  });

  final int bpm;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Diminuir BPM',
            visualDensity: VisualDensity.compact,
            onPressed: bpm <= 40 ? null : () => onChanged(bpm - 1),
            icon: const Icon(Icons.remove),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$bpm',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  height: 1,
                  color: AppTheme.accent,
                ),
              ),
              const Text(
                'BPM',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.2,
                  color: AppTheme.muted,
                ),
              ),
            ],
          ),
          IconButton(
            tooltip: 'Aumentar BPM',
            visualDensity: VisualDensity.compact,
            onPressed: bpm >= 300 ? null : () => onChanged(bpm + 1),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}
