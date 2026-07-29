import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:stagemap/data/local/audio_storage.dart';
import 'package:stagemap/data/models/song.dart';
import 'package:stagemap/data/repositories/song_repository.dart';
import 'package:stagemap/data/services/audio_normalize_service.dart';
import 'package:stagemap/data/services/local_import_service.dart';

final songRepositoryProvider = Provider<SongRepository>((ref) {
  return SongRepository();
});

final audioStorageProvider = Provider<AudioStorage>((ref) {
  return AudioStorage();
});

final audioNormalizeServiceProvider = Provider<AudioNormalizeService>((ref) {
  return AudioNormalizeService();
});

final localImportServiceProvider = Provider<LocalImportService>((ref) {
  return LocalImportService(
    songRepository: ref.watch(songRepositoryProvider),
    audioNormalizeService: ref.watch(audioNormalizeServiceProvider),
  );
});

final songsProvider =
    StateNotifierProvider<SongsNotifier, AsyncValue<List<Song>>>((ref) {
  return SongsNotifier(ref);
});

class SongsNotifier extends StateNotifier<AsyncValue<List<Song>>> {
  SongsNotifier(this._ref) : super(const AsyncValue.loading()) {
    refresh();
  }

  final Ref _ref;

  SongRepository get _repo => _ref.read(songRepositoryProvider);
  LocalImportService get _import => _ref.read(localImportServiceProvider);
  AudioStorage get _audio => _ref.read(audioStorageProvider);

  void refresh() {
    try {
      state = AsyncValue.data(_repo.getAll());
    } catch (error, stack) {
      state = AsyncValue.error(error, stack);
    }
  }

  Future<Song?> importLocalAudio() async {
    final result = await _import.pickAndImport();
    if (result.cancelled) return null;
    refresh();
    return result.song;
  }

  Future<void> deleteSong(Song song) async {
    await _audio.deleteFile(song.localAudioPath);
    await _repo.delete(song.id);
    refresh();
  }

  Future<Song> updateSong(Song song) async {
    final updated = song.copyWith(updatedAt: DateTime.now());
    await _repo.save(updated);
    refresh();
    return updated;
  }
}
