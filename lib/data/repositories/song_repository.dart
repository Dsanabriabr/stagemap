import 'package:stagemap/data/local/hive_boxes.dart';
import 'package:stagemap/data/models/scene.dart';
import 'package:stagemap/data/models/scene_validation.dart';
import 'package:stagemap/data/models/song.dart';

class SongRepository {
  List<Song> getAll() {
    final box = HiveBoxes.songsBox;
    final songs = box.values
        .map((raw) => Song.fromMap(Map<dynamic, dynamic>.from(raw)))
        .toList();
    songs.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return songs;
  }

  Song? getById(String id) {
    final raw = HiveBoxes.songsBox.get(id);
    if (raw == null) return null;
    return Song.fromMap(Map<dynamic, dynamic>.from(raw));
  }

  Future<void> save(Song song) async {
    validateScenesNoOverlap(song.scenes, durationMs: song.durationMs);
    await HiveBoxes.songsBox.put(song.id, song.toMap());
  }

  Future<void> delete(String id) async {
    await HiveBoxes.songsBox.delete(id);
  }

  Future<Song> upsertScenes(String songId, List<Scene> scenes) async {
    final song = getById(songId);
    if (song == null) {
      throw StateError('Song $songId not found');
    }
    final updated = song.copyWith(
      scenes: scenes,
      updatedAt: DateTime.now(),
    );
    await save(updated);
    return updated;
  }
}
