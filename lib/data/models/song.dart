import 'package:stagemap/data/models/scene.dart';

class Song {
  const Song({
    required this.id,
    required this.title,
    this.sourceUrl,
    required this.localAudioPath,
    this.thumbnailPath,
    this.durationMs = 0,
    this.bpm = 120,
    this.timeSignatureNumerator = 4,
    this.timeSignatureDenominator = 4,
    this.waveformSamples = const [],
    this.scenes = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String? sourceUrl;
  final String localAudioPath;
  final String? thumbnailPath;
  final int durationMs;
  final int bpm;
  final int timeSignatureNumerator;
  final int timeSignatureDenominator;
  final List<double> waveformSamples;
  final List<Scene> scenes;
  final DateTime createdAt;
  final DateTime updatedAt;

  Song copyWith({
    String? id,
    String? title,
    String? sourceUrl,
    String? localAudioPath,
    String? thumbnailPath,
    int? durationMs,
    int? bpm,
    int? timeSignatureNumerator,
    int? timeSignatureDenominator,
    List<double>? waveformSamples,
    List<Scene>? scenes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Song(
      id: id ?? this.id,
      title: title ?? this.title,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      localAudioPath: localAudioPath ?? this.localAudioPath,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      durationMs: durationMs ?? this.durationMs,
      bpm: bpm ?? this.bpm,
      timeSignatureNumerator:
          timeSignatureNumerator ?? this.timeSignatureNumerator,
      timeSignatureDenominator:
          timeSignatureDenominator ?? this.timeSignatureDenominator,
      waveformSamples: waveformSamples ?? this.waveformSamples,
      scenes: scenes ?? this.scenes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'sourceUrl': sourceUrl,
      'localAudioPath': localAudioPath,
      'thumbnailPath': thumbnailPath,
      'durationMs': durationMs,
      'bpm': bpm,
      'timeSignatureNumerator': timeSignatureNumerator,
      'timeSignatureDenominator': timeSignatureDenominator,
      'waveformSamples': waveformSamples,
      'scenes': scenes.map((s) => s.toMap()).toList(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Song.fromMap(Map<dynamic, dynamic> map) {
    final rawScenes = (map['scenes'] as List<dynamic>?) ?? const [];
    final rawSamples = (map['waveformSamples'] as List<dynamic>?) ?? const [];

    return Song(
      id: map['id'] as String,
      title: map['title'] as String,
      sourceUrl: map['sourceUrl'] as String?,
      localAudioPath: map['localAudioPath'] as String,
      thumbnailPath: map['thumbnailPath'] as String?,
      durationMs: (map['durationMs'] as int?) ?? 0,
      bpm: (map['bpm'] as int?) ?? 120,
      timeSignatureNumerator: (map['timeSignatureNumerator'] as int?) ?? 4,
      timeSignatureDenominator: (map['timeSignatureDenominator'] as int?) ?? 4,
      waveformSamples: rawSamples.map((e) => (e as num).toDouble()).toList(),
      scenes: rawScenes
          .map((e) => Scene.fromMap(Map<dynamic, dynamic>.from(e as Map)))
          .toList(),
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }
}
