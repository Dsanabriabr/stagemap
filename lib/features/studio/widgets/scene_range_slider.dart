import 'package:flutter/material.dart';
import 'package:stagemap/core/theme/app_theme.dart';
import 'package:stagemap/features/studio/scene_geometry.dart';

/// Dual-thumb range slider for scene start/end, tinted with [activeColor].
class SceneRangeSlider extends StatelessWidget {
  const SceneRangeSlider({
    super.key,
    required this.startMs,
    required this.endMs,
    required this.durationMs,
    required this.activeColor,
    required this.onChanged,
    this.minSpanMs = 1000,
  });

  final int startMs;
  final int endMs;
  final int durationMs;
  final Color activeColor;
  final void Function(int startMs, int endMs) onChanged;
  final int minSpanMs;

  static const _stepMs = 1000;

  void _nudgeStart(int deltaMs) {
    final max = durationMs;
    var nextStart = (startMs + deltaMs).clamp(0, max);
    var nextEnd = endMs;
    if (nextEnd - nextStart < minSpanMs) {
      nextEnd = (nextStart + minSpanMs).clamp(0, max);
      nextStart = (nextEnd - minSpanMs).clamp(0, max);
    }
    onChanged(nextStart, nextEnd);
  }

  void _nudgeEnd(int deltaMs) {
    final max = durationMs;
    var nextEnd = (endMs + deltaMs).clamp(0, max);
    var nextStart = startMs;
    if (nextEnd - nextStart < minSpanMs) {
      nextStart = (nextEnd - minSpanMs).clamp(0, max);
      nextEnd = (nextStart + minSpanMs).clamp(0, max);
    }
    onChanged(nextStart, nextEnd);
  }

  @override
  Widget build(BuildContext context) {
    final max = durationMs <= 0 ? 1.0 : durationMs.toDouble();
    final minGap = minSpanMs.toDouble().clamp(1.0, max).toDouble();
    var start = startMs.toDouble().clamp(0.0, max).toDouble();
    var end = endMs.toDouble().clamp(0.0, max).toDouble();
    if (end - start < minGap) {
      end = (start + minGap).clamp(0.0, max).toDouble();
      if (end - start < minGap) {
        start = (end - minGap).clamp(0.0, max).toDouble();
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              formatTimestampMs(start.round()),
              style: TextStyle(
                color: activeColor,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 8),
            _NudgeButton(
              icon: Icons.remove,
              activeColor: activeColor,
              onPressed: () => _nudgeStart(-_stepMs),
            ),
            const SizedBox(width: 6),
            _NudgeButton(
              icon: Icons.add,
              activeColor: activeColor,
              onPressed: () => _nudgeStart(_stepMs),
            ),
            const Spacer(),
            _NudgeButton(
              icon: Icons.remove,
              activeColor: activeColor,
              onPressed: () => _nudgeEnd(-_stepMs),
            ),
            const SizedBox(width: 6),
            _NudgeButton(
              icon: Icons.add,
              activeColor: activeColor,
              onPressed: () => _nudgeEnd(_stepMs),
            ),
            const SizedBox(width: 8),
            Text(
              formatTimestampMs(end.round()),
              style: TextStyle(
                color: activeColor,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: activeColor,
            inactiveTrackColor: activeColor.withValues(alpha: 0.22),
            thumbColor: activeColor,
            overlayColor: activeColor.withValues(alpha: 0.18),
            rangeThumbShape: const RoundRangeSliderThumbShape(
              enabledThumbRadius: 10,
            ),
            rangeTrackShape: const RoundedRectRangeSliderTrackShape(),
            trackHeight: 4,
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
          ),
          child: RangeSlider(
            values: RangeValues(start, end),
            min: 0,
            max: max,
            divisions:
                durationMs > 0 ? (durationMs / 100).ceil().clamp(1, 2000) : 1,
            onChanged: (values) {
              var nextStart = values.start.round();
              var nextEnd = values.end.round();
              if (nextEnd - nextStart < minSpanMs) {
                final movingStart =
                    (nextStart - startMs).abs() >= (nextEnd - endMs).abs();
                if (movingStart) {
                  nextEnd = (nextStart + minSpanMs).clamp(0, durationMs);
                } else {
                  nextStart = (nextEnd - minSpanMs).clamp(0, durationMs);
                }
              }
              onChanged(nextStart, nextEnd);
            },
          ),
        ),
        const Row(
          children: [
            Text(
              'Início',
              style: TextStyle(color: AppTheme.muted, fontSize: 12),
            ),
            Spacer(),
            Text(
              'Fim',
              style: TextStyle(color: AppTheme.muted, fontSize: 12),
            ),
          ],
        ),
      ],
    );
  }
}

/// Circular nudge control: natural = filled accent, icon = dialog background.
/// Pressed = white border + white icon.
class _NudgeButton extends StatefulWidget {
  const _NudgeButton({
    required this.icon,
    required this.activeColor,
    required this.onPressed,
  });

  final IconData icon;
  final Color activeColor;
  final VoidCallback onPressed;

  @override
  State<_NudgeButton> createState() => _NudgeButtonState();
}

class _NudgeButtonState extends State<_NudgeButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final iconColor = _pressed ? Colors.white : AppTheme.stage;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onPressed();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: widget.activeColor,
          shape: BoxShape.circle,
          border: Border.all(
            color: _pressed ? Colors.white : Colors.transparent,
            width: 1.5,
          ),
        ),
        alignment: Alignment.center,
        child: Icon(widget.icon, size: 16, color: iconColor),
      ),
    );
  }
}
