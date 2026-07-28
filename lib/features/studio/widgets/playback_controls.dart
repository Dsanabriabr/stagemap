import 'package:flutter/material.dart';
import 'package:stagemap/core/theme/app_theme.dart';
import 'package:stagemap/core/utils/duration_format.dart';

class PlaybackControls extends StatelessWidget {
  const PlaybackControls({
    super.key,
    required this.isPlaying,
    required this.isReady,
    required this.positionMs,
    required this.durationMs,
    required this.onPlayPause,
    required this.onStop,
  });

  final bool isPlaying;
  final bool isReady;
  final int positionMs;
  final int durationMs;
  final VoidCallback onPlayPause;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton.filled(
          onPressed: isReady ? onPlayPause : null,
          style: IconButton.styleFrom(
            backgroundColor: AppTheme.accent,
            foregroundColor: AppTheme.ink,
            disabledBackgroundColor: AppTheme.surface,
          ),
          iconSize: 32,
          icon: Icon(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
        ),
        const SizedBox(width: 8),
        IconButton(
          onPressed: isReady ? onStop : null,
          icon: const Icon(Icons.stop_rounded),
        ),
        const SizedBox(width: 16),
        Text(
          '${formatDurationMs(positionMs)} / ${formatDurationMs(durationMs)}',
          style: const TextStyle(
            fontFeatures: [FontFeature.tabularFigures()],
            fontSize: 16,
            color: AppTheme.muted,
          ),
        ),
      ],
    );
  }
}
