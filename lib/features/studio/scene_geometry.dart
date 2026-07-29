import 'dart:math' as math;

import 'package:stagemap/data/models/scene.dart';

/// Default palette for new scenes (ARGB).
const List<int> kSceneColorPalette = [
  0xFF2BB673,
  0xFF3B82F6,
  0xFFE8A838,
  0xFFE11D48,
  0xFFA855F7,
  0xFF06B6D4,
  0xFFF59E0B,
  0xFF14B8A6,
];

class SceneRangeSuggestion {
  const SceneRangeSuggestion({
    required this.startMs,
    required this.endMs,
    required this.colorValue,
  });

  final int startMs;
  final int endMs;
  final int colorValue;

  bool get isValid => endMs > startMs;
}

/// [audio_waveforms] draws each sample at `i * spacing` (plus a leading
/// spacing inset). It does **not** scale samples to the widget width.
///
/// Visual content width ≈ `sampleCount * spacing`.
/// Seek gestures, however, use `x / widgetWidth`.
///
/// To keep scene bars coherent with the waveform AND with seek, both tracks
/// must share the same width and the sample count must match that width:
/// `sampleCount = floor(width / spacing)`.
double waveformContentWidth({
  required int sampleCount,
  required double spacing,
}) {
  if (sampleCount <= 0 || spacing <= 0) return 0;
  return sampleCount * spacing;
}

int sampleCountForWidth({
  required double width,
  required double spacing,
}) {
  if (width <= 0 || spacing <= 0) return 0;
  return width ~/ spacing;
}

/// Maps a scene time range onto a horizontal track of [width].
/// Uses the same linear mapping as AudioFileWaveforms seek (`x / width`).
({double left, double width}) sceneLaneLayout({
  required int startMs,
  required int endMs,
  required int durationMs,
  required double width,
}) {
  if (durationMs <= 0 || width <= 0 || endMs <= startMs) {
    return (left: 0, width: 0);
  }
  final left = (startMs / durationMs) * width;
  final right = (endMs / durationMs) * width;
  return (left: left, width: math.max(0, right - left));
}

/// Resamples waveform amplitudes to [targetCount] so drawing fills the track.
List<double> resampleWaveform(List<double> source, int targetCount) {
  if (targetCount <= 0) return const [];
  if (source.isEmpty) return List<double>.filled(targetCount, 0);
  if (source.length == targetCount) return List<double>.from(source);
  if (targetCount == 1) return [source.first];

  return List<double>.generate(targetCount, (i) {
    final srcIndex = i * (source.length - 1) / (targetCount - 1);
    final left = srcIndex.floor().clamp(0, source.length - 1);
    final right = math.min(left + 1, source.length - 1);
    final frac = srcIndex - left;
    return source[left] * (1 - frac) + source[right] * frac;
  });
}

/// Suggests the next sequential gap for a new scene (no overlap).
SceneRangeSuggestion suggestNextSceneRange({
  required List<Scene> scenes,
  required int durationMs,
  required int playheadMs,
  int defaultLengthMs = 10000,
}) {
  final sorted = [...scenes]..sort((a, b) => a.startMs.compareTo(b.startMs));
  var start = playheadMs.clamp(0, math.max(0, durationMs));

  for (final scene in sorted) {
    if (start >= scene.startMs && start < scene.endMs) {
      start = scene.endMs;
    }
  }

  var end = math.min(durationMs, start + defaultLengthMs);
  for (final scene in sorted) {
    if (scene.startMs >= start) {
      end = math.min(end, scene.startMs);
      break;
    }
  }

  if (end <= start && durationMs > start) {
    end = durationMs;
    for (final scene in sorted) {
      if (scene.startMs > start) {
        end = scene.startMs;
        break;
      }
    }
  }

  final colorValue = kSceneColorPalette[scenes.length % kSceneColorPalette.length];
  return SceneRangeSuggestion(
    startMs: start.toInt(),
    endMs: end.toInt(),
    colorValue: colorValue,
  );
}

int? parseTimestampToMs(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return null;

  if (RegExp(r'^\d+$').hasMatch(text)) {
    return int.parse(text) * 1000;
  }

  final parts = text.split(':');
  if (parts.length == 2) {
    final minutes = int.tryParse(parts[0]);
    final seconds = double.tryParse(parts[1]);
    if (minutes == null || seconds == null || seconds >= 60) return null;
    return ((minutes * 60) + seconds) * 1000 ~/ 1;
  }
  if (parts.length == 3) {
    final hours = int.tryParse(parts[0]);
    final minutes = int.tryParse(parts[1]);
    final seconds = double.tryParse(parts[2]);
    if (hours == null || minutes == null || seconds == null) return null;
    if (minutes >= 60 || seconds >= 60) return null;
    return (((hours * 3600) + (minutes * 60) + seconds) * 1000).round();
  }
  return null;
}

String formatTimestampMs(int milliseconds) {
  final totalSeconds = math.max(0, milliseconds) ~/ 1000;
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}
