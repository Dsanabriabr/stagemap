import 'package:flutter/material.dart';
import 'package:stagemap/core/utils/duration_format.dart';
import 'package:stagemap/data/models/song.dart';

class SongListTile extends StatelessWidget {
  const SongListTile({
    super.key,
    required this.song,
    required this.onTap,
    required this.onDelete,
  });

  final Song song;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          Icons.graphic_eq_rounded,
          color: theme.colorScheme.primary,
        ),
      ),
      title: Text(
        song.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${song.durationMs <= 0 ? '—' : formatDurationMs(song.durationMs)}'
        '  ·  ${song.bpm} BPM  ·  '
        '${song.scenes.length} cena${song.scenes.length == 1 ? '' : 's'}',
        style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.65)),
      ),
      trailing: IconButton(
        tooltip: 'Remover',
        onPressed: onDelete,
        icon: const Icon(Icons.delete_outline),
      ),
    );
  }
}
