import 'package:flutter_test/flutter_test.dart';
import 'package:stagemap/data/models/scene.dart';
import 'package:stagemap/data/models/scene_validation.dart';

void main() {
  test('StageMap scene validation rejects overlap', () {
    expect(
      () => validateScenesNoOverlap(const [
        Scene(
          id: '1',
          songId: 's',
          title: 'A',
          startMs: 0,
          endMs: 10,
          colorValue: 1,
        ),
        Scene(
          id: '2',
          songId: 's',
          title: 'B',
          startMs: 5,
          endMs: 20,
          colorValue: 2,
        ),
      ]),
      throwsA(isA<SceneValidationException>()),
    );
  });
}
