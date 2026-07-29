import 'package:flutter/material.dart';
import 'package:stagemap/core/theme/app_theme.dart';
import 'package:stagemap/data/models/scene.dart';
import 'package:stagemap/features/studio/scene_geometry.dart';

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
}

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

Future<SceneEditorResult?> showSceneEditorSheet({
  required BuildContext context,
  required int durationMs,
  Scene? existing,
  required int initialStartMs,
  required int initialEndMs,
  required int initialColorValue,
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
  });

  final int durationMs;
  final Scene? existing;
  final int initialStartMs;
  final int initialEndMs;
  final int initialColorValue;

  @override
  State<_SceneEditorDialog> createState() => _SceneEditorDialogState();
}

class _SceneEditorDialogState extends State<_SceneEditorDialog> {
  late final TextEditingController _title;
  late final TextEditingController _subtitle;
  late final TextEditingController _details;
  late final TextEditingController _start;
  late final TextEditingController _end;
  late int _colorValue;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _title = TextEditingController(text: existing?.title ?? '');
    _subtitle = TextEditingController(text: existing?.subtitle ?? '');
    _details = TextEditingController(text: existing?.details ?? '');
    _start = TextEditingController(
      text: formatTimestampMs(existing?.startMs ?? widget.initialStartMs),
    );
    _end = TextEditingController(
      text: formatTimestampMs(existing?.endMs ?? widget.initialEndMs),
    );
    _colorValue = existing?.colorValue ?? widget.initialColorValue;
  }

  @override
  void dispose() {
    _title.dispose();
    _subtitle.dispose();
    _details.dispose();
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Informe um título.');
      return;
    }

    final startMs = parseTimestampToMs(_start.text);
    final endMs = parseTimestampToMs(_end.text);
    if (startMs == null || endMs == null) {
      setState(() => _error = 'Use tempos no formato m:ss (ex.: 1:20).');
      return;
    }
    if (endMs <= startMs) {
      setState(() => _error = 'O fim precisa ser depois do início.');
      return;
    }
    if (widget.durationMs > 0 && endMs > widget.durationMs) {
      setState(() => _error = 'O fim ultrapassa a duração da música.');
      return;
    }

    Navigator.of(context).pop(
      SceneEditorSaved(
        SceneDraft(
          title: title,
          subtitle: _nullable(_subtitle.text),
          details: _nullable(_details.text),
          startMs: startMs,
          endMs: endMs,
          colorValue: _colorValue,
        ),
      ),
    );
  }

  String? _nullable(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;

    return Dialog(
      backgroundColor: AppTheme.stage,
      insetPadding: const EdgeInsets.symmetric(horizontal: 48, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    isEditing ? 'Editar cena' : 'Nova cena',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _title,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Título',
                          hintText: 'Intro, Verso 1, Solo…',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _subtitle,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Subtítulo (opcional)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _details,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Detalhes (opcional)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _start,
                              decoration: const InputDecoration(
                                labelText: 'Início (m:ss)',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _end,
                              decoration: const InputDecoration(
                                labelText: 'Fim (m:ss)',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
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
                          style: const TextStyle(color: Color(0xFFFF6B6B)),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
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
      ),
    );
  }
}
