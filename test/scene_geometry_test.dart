import 'package:flutter_test/flutter_test.dart';
import 'package:stagemap/data/models/scene.dart';
import 'package:stagemap/features/studio/scene_geometry.dart';

void main() {
  group('sceneLaneLayout', () {
    test('maps start/end proportionally across width', () {
      final layout = sceneLaneLayout(
        startMs: 1000,
        endMs: 3000,
        durationMs: 10000,
        width: 200,
      );
      expect(layout.left, 20);
      expect(layout.width, 40);
    });
  });

  group('suggestNextSceneRange', () {
    test('starts at playhead when free', () {
      final suggestion = suggestNextSceneRange(
        scenes: const [],
        durationMs: 60000,
        playheadMs: 5000,
      );
      expect(suggestion.startMs, 5000);
      expect(suggestion.endMs, 15000);
      expect(suggestion.isValid, isTrue);
    });

    test('snaps past an occupied scene and clamps to next', () {
      final scenes = [
        const Scene(
          id: '1',
          songId: 's',
          title: 'Intro',
          startMs: 0,
          endMs: 10000,
          colorValue: 1,
        ),
        const Scene(
          id: '2',
          songId: 's',
          title: 'Chorus',
          startMs: 20000,
          endMs: 30000,
          colorValue: 2,
        ),
      ];
      final suggestion = suggestNextSceneRange(
        scenes: scenes,
        durationMs: 60000,
        playheadMs: 5000,
        defaultLengthMs: 10000,
      );
      expect(suggestion.startMs, 10000);
      expect(suggestion.endMs, 20000);
    });
  });

  group('parseTimestampToMs', () {
    test('parses m:ss', () {
      expect(parseTimestampToMs('1:20'), 80000);
      expect(parseTimestampToMs('0:05'), 5000);
    });
  });

  group('waveform width sync', () {
    test('sample count matches spacing grid', () {
      expect(sampleCountForWidth(width: 800, spacing: 4), 200);
      expect(
        waveformContentWidth(sampleCount: 200, spacing: 4),
        800,
      );
    });

    test('10s of 105s maps to ~9.5% of shared track', () {
      const durationMs = 105000;
      const trackWidth = 800.0;
      final layout = sceneLaneLayout(
        startMs: 0,
        endMs: 10000,
        durationMs: durationMs,
        width: trackWidth,
      );
      expect(layout.left, 0);
      expect(layout.width, closeTo(800 * 10 / 105, 0.01));
    });

    test('full song maps to full shared track', () {
      final layout = sceneLaneLayout(
        startMs: 0,
        endMs: 105000,
        durationMs: 105000,
        width: 800,
      );
      expect(layout.width, 800);
    });

    test('resampleWaveform preserves endpoints', () {
      final resampled = resampleWaveform([0, 1, 0], 5);
      expect(resampled.first, 0);
      expect(resampled.last, 0);
      expect(resampled.length, 5);
    });
  });
}
