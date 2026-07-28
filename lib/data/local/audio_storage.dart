import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class AudioStorage {
  Future<Directory> _audioDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'audio'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Copies [sourcePath] into app documents and returns the new absolute path.
  Future<String> importFile({
    required String sourcePath,
    required String songId,
  }) async {
    final dir = await _audioDir();
    final ext = p.extension(sourcePath).isEmpty ? '.mp3' : p.extension(sourcePath);
    final destPath = p.join(dir.path, '$songId$ext');
    await File(sourcePath).copy(destPath);
    return destPath;
  }

  Future<void> deleteFile(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }
}
