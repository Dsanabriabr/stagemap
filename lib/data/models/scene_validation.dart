import 'package:stagemap/data/models/scene.dart';

/// Day-1 rule: scenes must be sequential without overlap.
/// Overlaps are intentionally deferred to a later phase.
class SceneValidationException implements Exception {
  SceneValidationException(this.message);
  final String message;

  @override
  String toString() => message;
}

void validateScenesNoOverlap(List<Scene> scenes, {int? durationMs}) {
  final sorted = [...scenes]..sort((a, b) => a.startMs.compareTo(b.startMs));

  for (final scene in sorted) {
    if (scene.startMs < 0 || scene.endMs <= scene.startMs) {
      throw SceneValidationException(
        'Cena "${scene.title}" tem intervalo inválido.',
      );
    }
    if (durationMs != null &&
        durationMs > 0 &&
        scene.endMs > durationMs) {
      throw SceneValidationException(
        'Cena "${scene.title}" ultrapassa a duração da música.',
      );
    }
  }

  for (var i = 1; i < sorted.length; i++) {
    final prev = sorted[i - 1];
    final current = sorted[i];
    if (current.startMs < prev.endMs) {
      throw SceneValidationException(
        'Cenas não podem sobrepor no MVP: '
        '"${prev.title}" e "${current.title}".',
      );
    }
  }
}
