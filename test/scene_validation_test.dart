import 'package:flutter_test/flutter_test.dart';
import 'package:stagemap/data/models/scene.dart';
import 'package:stagemap/data/models/scene_validation.dart';

void main() {
  test('rejects overlapping scenes', () {
    final scenes = [
      const Scene(
        id: '1',
        songId: 's',
        title: 'Intro',
        startMs: 0,
        endMs: 1000,
        colorValue: 0xFFFF0000,
      ),
      const Scene(
        id: '2',
        songId: 's',
        title: 'Verse',
        startMs: 900,
        endMs: 2000,
        colorValue: 0xFF00FF00,
      ),
    ];

    expect(
      () => validateScenesNoOverlap(scenes),
      throwsA(isA<SceneValidationException>()),
    );
  });

  test('allows sequential scenes', () {
    final scenes = [
      const Scene(
        id: '1',
        songId: 's',
        title: 'Intro',
        startMs: 0,
        endMs: 1000,
        colorValue: 0xFFFF0000,
      ),
      const Scene(
        id: '2',
        songId: 's',
        title: 'Verse',
        startMs: 1000,
        endMs: 2000,
        colorValue: 0xFF00FF00,
      ),
    ];

    expect(() => validateScenesNoOverlap(scenes), returnsNormally);
  });
}
