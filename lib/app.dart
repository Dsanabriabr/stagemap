import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:stagemap/core/theme/app_theme.dart';
import 'package:stagemap/features/library/library_screen.dart';

class StageMapApp extends StatelessWidget {
  const StageMapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StageMap',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: const LibraryScreen(),
    );
  }
}

class StageMapRoot extends StatelessWidget {
  const StageMapRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProviderScope(child: StageMapApp());
  }
}
