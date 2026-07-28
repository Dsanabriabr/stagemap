class Scene {
  const Scene({
    required this.id,
    required this.songId,
    required this.title,
    this.subtitle,
    this.details,
    required this.startMs,
    required this.endMs,
    required this.colorValue,
    this.sortOrder = 0,
  });

  final String id;
  final String songId;
  final String title;
  final String? subtitle;
  final String? details;
  final int startMs;
  final int endMs;
  final int colorValue;
  final int sortOrder;

  Duration get start => Duration(milliseconds: startMs);
  Duration get end => Duration(milliseconds: endMs);

  Scene copyWith({
    String? id,
    String? songId,
    String? title,
    String? subtitle,
    String? details,
    int? startMs,
    int? endMs,
    int? colorValue,
    int? sortOrder,
  }) {
    return Scene(
      id: id ?? this.id,
      songId: songId ?? this.songId,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      details: details ?? this.details,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
      colorValue: colorValue ?? this.colorValue,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'songId': songId,
      'title': title,
      'subtitle': subtitle,
      'details': details,
      'startMs': startMs,
      'endMs': endMs,
      'colorValue': colorValue,
      'sortOrder': sortOrder,
    };
  }

  factory Scene.fromMap(Map<dynamic, dynamic> map) {
    return Scene(
      id: map['id'] as String,
      songId: map['songId'] as String,
      title: map['title'] as String,
      subtitle: map['subtitle'] as String?,
      details: map['details'] as String?,
      startMs: map['startMs'] as int,
      endMs: map['endMs'] as int,
      colorValue: map['colorValue'] as int,
      sortOrder: (map['sortOrder'] as int?) ?? 0,
    );
  }
}
