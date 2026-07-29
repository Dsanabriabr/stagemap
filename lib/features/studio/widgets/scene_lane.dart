import 'package:flutter/material.dart';
import 'package:stagemap/core/theme/app_theme.dart';
import 'package:stagemap/data/models/scene.dart';
import 'package:stagemap/features/studio/scene_geometry.dart';

/// Horizontal colored lane of scenes, kept in sync with waveform duration.
class SceneLane extends StatelessWidget {
  const SceneLane({
    super.key,
    required this.scenes,
    required this.durationMs,
    required this.selectedSceneId,
    required this.onSceneTap,
    required this.onSceneLongPress,
  });

  final List<Scene> scenes;
  final int durationMs;
  final String? selectedSceneId;
  final ValueChanged<Scene> onSceneTap;
  final void Function(Scene scene, Offset globalPosition) onSceneLongPress;

  @override
  Widget build(BuildContext context) {
    final sorted = [...scenes]..sort((a, b) => a.startMs.compareTo(b.startMs));

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;

        return Container(
          decoration: BoxDecoration(
            color: AppTheme.ink.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.surface),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              if (sorted.isEmpty)
                const Center(
                  child: Text(
                    'Sem cenas — toque + para mapear',
                    style: TextStyle(color: AppTheme.muted, fontSize: 12),
                  ),
                ),
              for (final scene in sorted)
                _SceneBand(
                  scene: scene,
                  durationMs: durationMs,
                  trackWidth: width,
                  trackHeight: height,
                  selected: scene.id == selectedSceneId,
                  onTap: () => onSceneTap(scene),
                  onLongPress: (globalPosition) =>
                      onSceneLongPress(scene, globalPosition),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SceneBand extends StatelessWidget {
  const _SceneBand({
    required this.scene,
    required this.durationMs,
    required this.trackWidth,
    required this.trackHeight,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  final Scene scene;
  final int durationMs;
  final double trackWidth;
  final double trackHeight;
  final bool selected;
  final VoidCallback onTap;
  final ValueChanged<Offset> onLongPress;

  @override
  Widget build(BuildContext context) {
    final layout = sceneLaneLayout(
      startMs: scene.startMs,
      endMs: scene.endMs,
      durationMs: durationMs,
      width: trackWidth,
    );
    if (layout.width <= 0) return const SizedBox.shrink();

    final color = Color(scene.colorValue);
    final label = scene.title;

    return Positioned(
      left: layout.left,
      width: layout.width,
      top: 0,
      height: trackHeight,
      child: GestureDetector(
        onTap: onTap,
        onLongPressStart: (details) => onLongPress(details.globalPosition),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          margin: const EdgeInsets.symmetric(horizontal: 1, vertical: 2),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: selected ? 0.92 : 0.78),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? Colors.white : color.withValues(alpha: 0.9),
              width: selected ? 2 : 1,
            ),
          ),
          alignment: Alignment.centerLeft,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _contrastColor(color),
              fontWeight: FontWeight.w700,
              fontSize: layout.width < 56 ? 10 : 12,
            ),
          ),
        ),
      ),
    );
  }

  Color _contrastColor(Color background) {
    final luminance = background.computeLuminance();
    return luminance > 0.55 ? const Color(0xFF12151A) : Colors.white;
  }
}
