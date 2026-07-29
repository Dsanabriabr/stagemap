import 'package:flutter/material.dart';
import 'package:stagemap/core/theme/app_theme.dart';
import 'package:stagemap/data/models/scene.dart';
import 'package:stagemap/features/studio/scene_geometry.dart';
import 'package:stagemap/features/studio/widgets/full_screen_text_editor.dart';
import 'package:stagemap/features/studio/widgets/studio_dialog_shell.dart';

sealed class SceneDetailsSheetResult {
  const SceneDetailsSheetResult();
}

class SceneDetailsSaved extends SceneDetailsSheetResult {
  const SceneDetailsSaved(this.details);
  final String details;
}

class SceneDetailsRequestEdit extends SceneDetailsSheetResult {
  const SceneDetailsRequestEdit();
}

Future<SceneDetailsSheetResult?> showSceneDetailsSheet({
  required BuildContext context,
  required Scene scene,
}) {
  return showDialog<SceneDetailsSheetResult>(
    context: context,
    barrierColor: Colors.black54,
    builder: (context) => _SceneDetailsDialog(scene: scene),
  );
}

class _SceneDetailsDialog extends StatefulWidget {
  const _SceneDetailsDialog({required this.scene});

  final Scene scene;

  @override
  State<_SceneDetailsDialog> createState() => _SceneDetailsDialogState();
}

class _SceneDetailsDialogState extends State<_SceneDetailsDialog> {
  late String _details;
  late final String _originalDetails;

  @override
  void initState() {
    super.initState();
    _details = widget.scene.details ?? '';
    _originalDetails = _details;
  }

  Future<void> _editDetails() async {
    final updated = await openFullScreenTextEditor(
      context: context,
      title: 'Details',
      initialText: _details,
      hintText: 'Notas da cena, cues, combinações…',
    );
    if (updated == null || !mounted) return;
    setState(() => _details = updated);
  }

  void _close() {
    final trimmed = _details.trim();
    final original = _originalDetails.trim();
    if (trimmed != original) {
      Navigator.of(context).pop(SceneDetailsSaved(trimmed));
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final hasDetails = _details.trim().isNotEmpty;
    final rangeLabel =
        '${formatTimestampMs(widget.scene.startMs)} – ${formatTimestampMs(widget.scene.endMs)}';

    return StudioDialogShell(
      maxWidth: 480,
      maxHeight: 300,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: widget.scene.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const TextSpan(text: '  '),
                        TextSpan(
                          text: rangeLabel,
                          style: const TextStyle(
                            fontSize: 13,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Editar detalhes',
                  onPressed: _editDetails,
                  icon: const Icon(Icons.notes_outlined),
                ),
                IconButton(
                  tooltip: 'Editar cena',
                  onPressed: () => Navigator.of(context).pop(
                    const SceneDetailsRequestEdit(),
                  ),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  onPressed: _close,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 180),
              child: SingleChildScrollView(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Text(
                    hasDetails ? _details.trim() : 'Sem detalhes ainda.',
                    style: TextStyle(
                      color: hasDetails ? Colors.white : AppTheme.muted,
                      height: 1.4,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
