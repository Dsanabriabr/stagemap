import 'package:flutter/material.dart';
import 'package:stagemap/core/theme/app_theme.dart';

/// Compact dialog frame for non-keyboard content (scene range/color, details view).
class StudioDialogShell extends StatelessWidget {
  const StudioDialogShell({
    super.key,
    required this.child,
    this.maxWidth = 520,
    this.maxHeight = 360,
  });

  final Widget child;
  final double maxWidth;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // Cap height to the screen; no keyboard padding — text editing is full-screen.
    final capped = (media.size.height * 0.82).clamp(200.0, maxHeight);

    return Dialog(
      backgroundColor: AppTheme.stage,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: capped,
        ),
        child: child,
      ),
    );
  }
}
