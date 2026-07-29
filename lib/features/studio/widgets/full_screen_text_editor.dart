import 'package:flutter/material.dart';
import 'package:stagemap/core/theme/app_theme.dart';

/// Full-screen text editor (Notes-style) for landscape + keyboard.
///
/// Returns trimmed text on Done, or `null` on Cancel.
Future<String?> openFullScreenTextEditor({
  required BuildContext context,
  required String title,
  required String initialText,
  String hintText = '',
  bool singleLine = false,
}) {
  return Navigator.of(context, rootNavigator: true).push<String>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => FullScreenTextEditor(
        title: title,
        initialText: initialText,
        hintText: hintText,
        singleLine: singleLine,
      ),
    ),
  );
}

class FullScreenTextEditor extends StatefulWidget {
  const FullScreenTextEditor({
    super.key,
    required this.title,
    required this.initialText,
    this.hintText = '',
    this.singleLine = false,
  });

  final String title;
  final String initialText;
  final String hintText;
  final bool singleLine;

  @override
  State<FullScreenTextEditor> createState() => _FullScreenTextEditorState();
}

class _FullScreenTextEditorState extends State<FullScreenTextEditor> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
    _focusNode = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _cancel() => Navigator.of(context).pop();

  void _done() => Navigator.of(context).pop(_controller.text.trim());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.ink,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: AppTheme.ink,
        leadingWidth: 96,
        leading: TextButton(
          onPressed: _cancel,
          child: const Text('Cancel'),
        ),
        title: Text(
          widget.title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        actions: [
          TextButton(
            onPressed: _done,
            child: Text(
              'Done',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            autofocus: true,
            maxLines: widget.singleLine ? 1 : null,
            expands: !widget.singleLine,
            textAlignVertical: TextAlignVertical.top,
            keyboardType: widget.singleLine
                ? TextInputType.text
                : TextInputType.multiline,
            textInputAction: widget.singleLine
                ? TextInputAction.done
                : TextInputAction.newline,
            onSubmitted: widget.singleLine ? (_) => _done() : null,
            style: const TextStyle(fontSize: 18, height: 1.4),
            decoration: InputDecoration(
              hintText: widget.hintText,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
            scrollPadding: const EdgeInsets.all(24),
          ),
        ),
      ),
    );
  }
}
