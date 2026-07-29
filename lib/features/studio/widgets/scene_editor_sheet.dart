import 'package:flutter/material.dart';
import 'package:stagemap/core/theme/app_theme.dart';
import 'package:stagemap/data/models/scene.dart';
import 'package:stagemap/data/models/scene_validation.dart';
import 'package:stagemap/features/studio/scene_geometry.dart';
import 'package:stagemap/features/studio/widgets/full_screen_text_editor.dart';
import 'package:stagemap/features/studio/widgets/scene_range_slider.dart';
import 'package:stagemap/features/studio/widgets/studio_dialog_shell.dart';

class SceneDraft {
  const SceneDraft({
    required this.title,
    this.subtitle,
    this.details,
    required this.startMs,
    required this.endMs,
    required this.colorValue,
  });

  final String title;
  final String? subtitle;
  final String? details;
  final int startMs;
  final int endMs;
  final int colorValue;

  SceneDraft copyWith({
    String? title,
    String? subtitle,
    Object? details = _sentinel,
    int? startMs,
    int? endMs,
    int? colorValue,
  }) {
    return SceneDraft(
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      details: identical(details, _sentinel) ? this.details : details as String?,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
      colorValue: colorValue ?? this.colorValue,
    );
  }
}

const Object _sentinel = Object();

sealed class SceneEditorResult {
  const SceneEditorResult();
}

class SceneEditorSaved extends SceneEditorResult {
  const SceneEditorSaved(this.draft);
  final SceneDraft draft;
}

class SceneEditorDeleted extends SceneEditorResult {
  const SceneEditorDeleted();
}

class SceneEditorOpenDetails extends SceneEditorResult {
  const SceneEditorOpenDetails(this.draft);
  final SceneDraft draft;
}

Future<SceneEditorResult?> showSceneEditorSheet({
  required BuildContext context,
  required int durationMs,
  Scene? existing,
  required int initialStartMs,
  required int initialEndMs,
  required int initialColorValue,
  String? initialTitle,
  String? initialSubtitle,
  String? initialDetails,
  List<Scene> otherScenes = const [],
}) {
  return showDialog<SceneEditorResult>(
    context: context,
    barrierColor: Colors.black54,
    builder: (context) {
      return _SceneEditorDialog(
        durationMs: durationMs,
        existing: existing,
        initialStartMs: initialStartMs,
        initialEndMs: initialEndMs,
        initialColorValue: initialColorValue,
        initialTitle: initialTitle,
        initialSubtitle: initialSubtitle,
        initialDetails: initialDetails,
        otherScenes: otherScenes,
      );
    },
  );
}

class _SceneEditorDialog extends StatefulWidget {
  const _SceneEditorDialog({
    required this.durationMs,
    required this.existing,
    required this.initialStartMs,
    required this.initialEndMs,
    required this.initialColorValue,
    this.initialTitle,
    this.initialSubtitle,
    this.initialDetails,
    this.otherScenes = const [],
  });

  final int durationMs;
  final Scene? existing;
  final int initialStartMs;
  final int initialEndMs;
  final int initialColorValue;
  final String? initialTitle;
  final String? initialSubtitle;
  final String? initialDetails;
  final List<Scene> otherScenes;

  @override
  State<_SceneEditorDialog> createState() => _SceneEditorDialogState();
}

class _SceneEditorDialogState extends State<_SceneEditorDialog> {
  late String _title;
  late int _startMs;
  late int _endMs;
  late int _colorValue;
  late String? _subtitle;
  late String? _details;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _title = widget.initialTitle ?? existing?.title ?? '';
    _startMs = existing?.startMs ?? widget.initialStartMs;
    _endMs = existing?.endMs ?? widget.initialEndMs;
    _colorValue = existing?.colorValue ?? widget.initialColorValue;
    _subtitle = widget.initialSubtitle ?? existing?.subtitle;
    _details = widget.initialDetails ?? existing?.details;
    _error = _overlapMessage(
      title: _title.trim().isEmpty ? 'Cena' : _title.trim(),
    );
  }

  SceneDraft _currentDraft() {
    return SceneDraft(
      title: _title.trim().isEmpty ? 'Cena' : _title.trim(),
      subtitle: _subtitle,
      details: _details,
      startMs: _startMs,
      endMs: _endMs,
      colorValue: _colorValue,
    );
  }

  Future<void> _editTitle() async {
    final updated = await openFullScreenTextEditor(
      context: context,
      title: 'Title',
      initialText: _title,
      hintText: 'Intro, Verso 1, Solo…',
      singleLine: true,
    );
    if (updated == null || !mounted) return;
    setState(() {
      _title = updated;
      _error = null;
    });
  }

  void _openDetails() {
    Navigator.of(context).pop(SceneEditorOpenDetails(_currentDraft()));
  }

  /// Live overlap check so the user can fix range without losing draft data.
  String? _overlapMessage({String title = 'Cena'}) {
    if (_endMs <= _startMs) return null;
    final candidate = Scene(
      id: widget.existing?.id ?? 'draft',
      songId: widget.existing?.songId ?? 'draft',
      title: title,
      subtitle: _subtitle,
      details: _details,
      startMs: _startMs,
      endMs: _endMs,
      colorValue: _colorValue,
    );
    try {
      validateScenesNoOverlap(
        [...widget.otherScenes, candidate],
        durationMs: widget.durationMs > 0 ? widget.durationMs : null,
      );
      return null;
    } on SceneValidationException catch (error) {
      return '$error\nNão será possível salvar até ajustar início/fim.';
    }
  }

  void _onRangeChanged(int start, int end) {
    setState(() {
      _startMs = start;
      _endMs = end;
      _error = _overlapMessage(
        title: _title.trim().isEmpty ? 'Cena' : _title.trim(),
      );
    });
  }

  void _submit() {
    final title = _title.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Informe um título.');
      return;
    }
    if (_endMs <= _startMs) {
      setState(() => _error = 'O fim precisa ser depois do início.');
      return;
    }
    if (widget.durationMs > 0 && _endMs > widget.durationMs) {
      setState(() => _error = 'O fim ultrapassa a duração da música.');
      return;
    }

    final overlap = _overlapMessage(title: title);
    if (overlap != null) {
      setState(() => _error = overlap);
      return;
    }

    Navigator.of(context).pop(
      SceneEditorSaved(
        SceneDraft(
          title: title,
          subtitle: _subtitle,
          details: _details,
          startMs: _startMs,
          endMs: _endMs,
          colorValue: _colorValue,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    final activeColor = Color(_colorValue);
    final hasTitle = _title.trim().isNotEmpty;

    return StudioDialogShell(
      maxWidth: 520,
      maxHeight: 360,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    isEditing ? 'Editar cena' : 'Nova cena',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Add detail',
                  onPressed: _openDetails,
                  icon: const Icon(Icons.notes_outlined),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Título',
              style: TextStyle(
                color: AppTheme.muted,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            Material(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: _editTitle,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          hasTitle ? _title.trim() : 'Intro, Verso 1, Solo…',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: hasTitle ? Colors.white : AppTheme.muted,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppTheme.muted),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SceneRangeSlider(
              startMs: _startMs,
              endMs: _endMs,
              durationMs: widget.durationMs,
              activeColor: activeColor,
              onChanged: _onRangeChanged,
            ),
            const SizedBox(height: 16),
            const Text(
              'Cor',
              style: TextStyle(
                color: AppTheme.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final color in kSceneColorPalette)
                  GestureDetector(
                    onTap: () => setState(() => _colorValue = color),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: Color(color),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _colorValue == color
                              ? Colors.white
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(color: Color(0xFFFF6B6B), height: 1.35),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                if (isEditing)
                  TextButton(
                    onPressed: () =>
                        Navigator.of(context).pop(const SceneEditorDeleted()),
                    child: const Text(
                      'Excluir',
                      style: TextStyle(color: Color(0xFFFF6B6B)),
                    ),
                  ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _submit,
                  child: Text(isEditing ? 'Salvar' : 'Adicionar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
