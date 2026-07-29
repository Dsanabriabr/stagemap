import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_audio/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_audio/return_code.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Normalizes imported audio to an iOS/Android-friendly AAC/M4A file.
///
/// Many "mp3" exports from video converters are malformed for Core Audio
/// (OSStatus 1685348671 / dta?). Re-encoding fixes that reliably.
class AudioNormalizeService {
  Future<Directory> _audioDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'audio'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Imports [sourcePath] into app storage as `.m4a` when needed.
  /// Returns the absolute path of the playable file.
  Future<String> importPlayable({
    required String sourcePath,
    required String songId,
  }) async {
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw StateError('Arquivo de origem não encontrado.');
    }
    if (await source.length() <= 0) {
      throw StateError('Arquivo de áudio vazio ou inválido.');
    }

    final dir = await _audioDir();
    final ext = p.extension(sourcePath).toLowerCase();
    final alreadyFriendly = ext == '.m4a' || ext == '.aac' || ext == '.wav';

    if (alreadyFriendly) {
      final destPath = p.join(dir.path, '$songId$ext');
      await source.copy(destPath);
      return destPath;
    }

    final rawPath = p.join(dir.path, '$songId.raw$ext');
    final m4aPath = p.join(dir.path, '$songId.m4a');
    await source.copy(rawPath);

    try {
      await _convertToM4a(inputPath: rawPath, outputPath: m4aPath);
    } finally {
      final raw = File(rawPath);
      if (await raw.exists()) {
        await raw.delete();
      }
    }

    final out = File(m4aPath);
    if (!await out.exists() || await out.length() <= 0) {
      throw StateError(
        'Não foi possível converter o áudio para um formato compatível.',
      );
    }
    return m4aPath;
  }

  /// Re-encodes an existing stored file to m4a (used when preparePlayer fails).
  Future<String> reencodeToM4a({
    required String inputPath,
    required String songId,
  }) async {
    final dir = await _audioDir();
    final m4aPath = p.join(dir.path, '$songId.m4a');
    if (p.equals(inputPath, m4aPath)) {
      final tempIn = p.join(dir.path, '$songId.reencode_src');
      await File(inputPath).copy(tempIn);
      try {
        await _convertToM4a(inputPath: tempIn, outputPath: m4aPath);
      } finally {
        final tmp = File(tempIn);
        if (await tmp.exists()) await tmp.delete();
      }
    } else {
      await _convertToM4a(inputPath: inputPath, outputPath: m4aPath);
      final original = File(inputPath);
      if (await original.exists()) {
        await original.delete();
      }
    }
    return m4aPath;
  }

  Future<void> _convertToM4a({
    required String inputPath,
    required String outputPath,
  }) async {
    final session = await FFmpegKit.executeWithArguments([
      '-y',
      '-i',
      inputPath,
      '-vn',
      '-c:a',
      'aac',
      '-b:a',
      '192k',
      outputPath,
    ]);
    final code = await session.getReturnCode();
    if (!ReturnCode.isSuccess(code)) {
      final failStack = await session.getFailStackTrace();
      final logs = await session.getAllLogsAsString();
      throw StateError(
        'Conversão de áudio falhou'
        '${failStack != null ? ': $failStack' : ''}'
        '${logs != null && logs.isNotEmpty ? ' ($logs)' : ''}',
      );
    }
  }
}
