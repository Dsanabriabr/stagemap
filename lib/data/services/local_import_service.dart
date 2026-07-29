import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:stagemap/data/models/song.dart';
import 'package:stagemap/data/repositories/song_repository.dart';
import 'package:stagemap/data/services/audio_normalize_service.dart';
import 'package:uuid/uuid.dart';

class LocalImportResult {
  const LocalImportResult({required this.song, this.cancelled = false});

  final Song? song;
  final bool cancelled;
}

class LocalImportService {
  LocalImportService({
    required SongRepository songRepository,
    required AudioNormalizeService audioNormalizeService,
    Uuid? uuid,
  })  : _songs = songRepository,
        _normalize = audioNormalizeService,
        _uuid = uuid ?? const Uuid();

  final SongRepository _songs;
  final AudioNormalizeService _normalize;
  final Uuid _uuid;

  Future<LocalImportResult> pickAndImport() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['mp3', 'm4a', 'wav', 'aac', 'ogg', 'flac'],
      allowMultiple: false,
      withData: false,
    );

    if (result == null || result.files.isEmpty) {
      return const LocalImportResult(song: null, cancelled: true);
    }

    final file = result.files.single;
    final path = file.path;
    if (path == null) {
      throw StateError('Não foi possível acessar o caminho do arquivo.');
    }

    final id = _uuid.v4();
    final storedPath = await _normalize.importPlayable(
      sourcePath: path,
      songId: id,
    );
    final now = DateTime.now();
    final title = _titleFromFilename(file.name);

    final song = Song(
      id: id,
      title: title,
      localAudioPath: storedPath,
      createdAt: now,
      updatedAt: now,
    );

    await _songs.save(song);
    return LocalImportResult(song: song);
  }

  String _titleFromFilename(String filename) {
    final base = p.basenameWithoutExtension(filename).trim();
    if (base.isEmpty) return 'Nova música';
    return base.replaceAll('_', ' ');
  }
}
