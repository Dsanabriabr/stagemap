import 'dart:async';
import 'dart:io';

import 'package:audio_waveforms/audio_waveforms.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:stagemap/core/theme/app_theme.dart';
import 'package:stagemap/data/models/scene.dart';
import 'package:stagemap/data/models/scene_validation.dart';
import 'package:stagemap/data/models/song.dart';
import 'package:stagemap/features/library/providers/library_providers.dart';
import 'package:stagemap/features/studio/scene_geometry.dart';
import 'package:stagemap/features/studio/widgets/bpm_control.dart';
import 'package:stagemap/features/studio/widgets/playback_controls.dart';
import 'package:stagemap/features/studio/widgets/scene_details_sheet.dart';
import 'package:stagemap/features/studio/widgets/scene_editor_sheet.dart';
import 'package:stagemap/features/studio/widgets/scene_lane.dart';
import 'package:uuid/uuid.dart';

enum _SceneAction { clone, edit }

class StudioScreen extends ConsumerStatefulWidget {
  const StudioScreen({super.key, required this.songId});

  final String songId;

  @override
  ConsumerState<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends ConsumerState<StudioScreen> {
  late final PlayerController _player;
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<int>? _durationSub;
  StreamSubscription<void>? _completionSub;

  Song? _song;
  List<double> _sourceWaveform = const [];
  List<double> _waveformData = const [];
  int _positionMs = 0;
  int _durationMs = 0;
  bool _ready = false;
  bool _loading = true;
  String? _error;
  String? _selectedSceneId;
  double? _syncedTrackWidth;
  bool _syncingWaveform = false;

  static const _uuid = Uuid();

  static const _waveStyle = PlayerWaveStyle(
    fixedWaveColor: AppTheme.muted,
    liveWaveColor: AppTheme.accent,
    seekLineColor: Colors.white,
    spacing: 4,
    waveThickness: 2.5,
    scaleFactor: 80,
    showSeekLine: true,
  );

  @override
  void initState() {
    super.initState();
    _player = PlayerController()
      ..updateFrequency = UpdateFrequency.medium
      ..overrideAudioSession = true;
    _stateSub = _player.onPlayerStateChanged.listen((_) {
      if (mounted) setState(() {});
    });
    _durationSub = _player.onCurrentDurationChanged.listen((ms) {
      if (mounted) setState(() => _positionMs = ms);
    });
    _completionSub = _player.onCompletion.listen((_) {
      if (mounted) setState(() => _positionMs = 0);
    });
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final song = ref.read(songRepositoryProvider).getById(widget.songId);
    if (song == null) {
      setState(() {
        _loading = false;
        _error = 'Música não encontrada.';
      });
      return;
    }

    setState(() {
      _song = song;
      _durationMs = song.durationMs;
      _sourceWaveform = song.waveformSamples;
      _waveformData = song.waveformSamples;
    });

    final file = File(song.localAudioPath);
    if (!await file.exists()) {
      setState(() {
        _loading = false;
        _error = 'Arquivo de áudio não encontrado neste dispositivo.';
      });
      return;
    }

    try {
      var audioPath = song.localAudioPath;
      try {
        await _player.preparePlayer(
          path: audioPath,
          shouldExtractWaveform: false,
        );
      } catch (prepareError) {
        // Some video→mp3 exports are invalid for Core Audio (OSStatus 1685348671 / 'dta?').
        if (mounted) {
          setState(() {
            _error = null;
            _loading = true;
          });
        }
        final normalized = await ref
            .read(audioNormalizeServiceProvider)
            .reencodeToM4a(inputPath: audioPath, songId: song.id);
        audioPath = normalized;
        try {
          await _player.release();
        } catch (_) {
          // Prepare may have failed before a player session existed.
        }
        await _player.preparePlayer(
          path: audioPath,
          shouldExtractWaveform: false,
        );
        final repaired = song.copyWith(localAudioPath: audioPath);
        await ref.read(songsProvider.notifier).updateSong(repaired);
        _song = repaired;
      }
      await _player.setFinishMode(finishMode: FinishMode.pause);

      final maxDuration = _player.maxDuration;
      final durationMs = maxDuration > 0 ? maxDuration : song.durationMs;
      final currentSong = _song ?? song;

      List<double> sourceWaves = currentSong.waveformSamples;
      if (sourceWaves.isEmpty) {
        // Dense extract; layout sync resamples to the visible track width.
        sourceWaves = await _player.waveformExtraction.extractWaveformData(
          path: audioPath,
          noOfSamples: 400,
        );
      }

      final needsPersist = durationMs != currentSong.durationMs ||
          (currentSong.waveformSamples.isEmpty && sourceWaves.isNotEmpty);

      if (needsPersist) {
        final updated = currentSong.copyWith(
          durationMs: durationMs,
          waveformSamples: sourceWaves,
        );
        await ref.read(songsProvider.notifier).updateSong(updated);
        _song = updated;
      }

      if (!mounted) return;
      setState(() {
        _durationMs = durationMs;
        _sourceWaveform = sourceWaves;
        _waveformData = sourceWaves;
        _ready = true;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error =
            'Falha ao preparar áudio. O arquivo pode estar em um formato '
            'inválido para o player. Tente reimportar (MP3 será convertido '
            'automaticamente para M4A).\n\nDetalhe: $error';
      });
    }
  }

  /// Keeps scene lane + waveform on the same pixel timeline.
  ///
  /// audio_waveforms draws `sampleCount * spacing` wide — not the full
  /// widget box. We force sampleCount to match the shared track width.
  void _syncWaveformToTrackWidth(double availableWidth) {
    if (!_ready || availableWidth <= 0) return;

    final samples = sampleCountForWidth(
      width: availableWidth,
      spacing: _waveStyle.spacing,
    );
    if (samples <= 0) return;

    final trackWidth = waveformContentWidth(
      sampleCount: samples,
      spacing: _waveStyle.spacing,
    );
    if (_syncedTrackWidth == trackWidth &&
        _waveformData.length == samples) {
      return;
    }

    final display = resampleWaveform(_sourceWaveform, samples);
    setState(() {
      _syncedTrackWidth = trackWidth;
      _waveformData = display;
    });

    // Refresh cache with a native extract at this density when possible.
    if (!_syncingWaveform &&
        _song != null &&
        _sourceWaveform.length != samples) {
      _refreshSourceWaveform(samples);
    }
  }

  Future<void> _refreshSourceWaveform(int samples) async {
    final song = _song;
    if (song == null || _syncingWaveform) return;
    _syncingWaveform = true;
    try {
      final waves = await _player.waveformExtraction.extractWaveformData(
        path: song.localAudioPath,
        noOfSamples: samples,
      );
      if (!mounted || waves.isEmpty) return;
      final updated = song.copyWith(waveformSamples: waves);
      await ref.read(songsProvider.notifier).updateSong(updated);
      if (!mounted) return;
      setState(() {
        _song = updated;
        _sourceWaveform = waves;
        _waveformData = resampleWaveform(waves, samples);
      });
    } catch (_) {
      // Keep resampled cache; native extract is best-effort.
    } finally {
      _syncingWaveform = false;
    }
  }

  Future<void> _togglePlay() async {
    if (!_ready) return;
    if (_player.playerState.isPlaying) {
      await _player.pausePlayer();
    } else {
      await _player.startPlayer();
    }
  }

  Future<void> _stop() async {
    if (!_ready) return;
    await _player.pausePlayer();
    await _player.seekTo(0);
    setState(() => _positionMs = 0);
  }

  Future<void> _onBpmChanged(int bpm) async {
    final song = _song;
    if (song == null || bpm == song.bpm) return;
    final updated = song.copyWith(bpm: bpm);
    await ref.read(songsProvider.notifier).updateSong(updated);
    if (!mounted) return;
    setState(() => _song = updated);
  }

  Future<void> _onSceneTap(Scene scene) async {
    await _seekToScene(scene);
    if (!mounted) return;
    final result = await showSceneDetailsSheet(context: context, scene: scene);
    if (!mounted || result == null) return;
    if (result is SceneDetailsSaved) {
      await _updateSceneDetails(scene, result.details);
      return;
    }
    if (result is SceneDetailsRequestEdit) {
      await _openEditScene(scene);
    }
  }

  Future<void> _onSceneLongPress(Scene scene, Offset globalPosition) async {
    setState(() => _selectedSceneId = scene.id);
    final action = await showMenu<_SceneAction>(
      context: context,
      position: RelativeRect.fromLTRB(
        globalPosition.dx,
        globalPosition.dy,
        globalPosition.dx + 1,
        globalPosition.dy + 1,
      ),
      items: const [
        PopupMenuItem(
          value: _SceneAction.clone,
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.copy_all_outlined),
            title: Text('Clonar'),
          ),
        ),
        PopupMenuItem(
          value: _SceneAction.edit,
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.edit_outlined),
            title: Text('Editar'),
          ),
        ),
      ],
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _SceneAction.clone:
        await _cloneScene(scene);
      case _SceneAction.edit:
        await _openEditScene(scene);
    }
  }

  Future<void> _cloneScene(Scene source) async {
    final song = _song;
    if (song == null || !_ready || _durationMs <= 0) return;

    final sorted = [...song.scenes]
      ..sort((a, b) => a.startMs.compareTo(b.startMs));
    if (sorted.isEmpty) return;

    final last = sorted.last;
    final length = source.endMs - source.startMs;
    final start = last.endMs;
    final end = start + length;
    if (end > _durationMs || end <= start) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não há espaço após a última cena para clonar sem sobrepor.',
          ),
        ),
      );
      return;
    }

    await _upsertScene(
      draft: SceneDraft(
        title: source.title,
        subtitle: source.subtitle,
        details: source.details,
        startMs: start,
        endMs: end,
        colorValue: source.colorValue,
      ),
    );
  }

  Future<void> _updateSceneDetails(Scene scene, String details) async {
    final song = _song;
    if (song == null) return;
    final trimmed = details.trim();
    await _upsertScene(
      existingId: scene.id,
      draft: SceneDraft(
        title: scene.title,
        subtitle: scene.subtitle,
        details: trimmed.isEmpty ? null : trimmed,
        startMs: scene.startMs,
        endMs: scene.endMs,
        colorValue: scene.colorValue,
      ),
    );
  }

  Future<void> _seekToScene(Scene scene) async {
    if (!_ready) return;
    setState(() => _selectedSceneId = scene.id);
    await _player.seekTo(scene.startMs);
    setState(() => _positionMs = scene.startMs);
  }

  Future<void> _openCreateScene() async {
    final song = _song;
    if (song == null || !_ready || _durationMs <= 0) return;

    final suggestion = suggestNextSceneRange(
      scenes: song.scenes,
      durationMs: _durationMs,
      playheadMs: _positionMs,
    );
    if (!suggestion.isValid) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não há espaço livre para uma nova cena sem sobrepor.'),
        ),
      );
      return;
    }

    await _runSceneEditorFlow(
      existing: null,
      draft: SceneDraft(
        title: '',
        startMs: suggestion.startMs,
        endMs: suggestion.endMs,
        colorValue: suggestion.colorValue,
      ),
    );
  }

  Future<void> _openEditScene(Scene scene) async {
    if (!_ready) return;
    await _runSceneEditorFlow(
      existing: scene,
      draft: SceneDraft(
        title: scene.title,
        subtitle: scene.subtitle,
        details: scene.details,
        startMs: scene.startMs,
        endMs: scene.endMs,
        colorValue: scene.colorValue,
      ),
    );
  }

  /// Editor ↔ details navigation loop.
  Future<void> _runSceneEditorFlow({
    required Scene? existing,
    required SceneDraft draft,
  }) async {
    var workingDraft = draft;
    var workingExisting = existing;

    while (mounted) {
      final result = await showSceneEditorSheet(
        context: context,
        durationMs: _durationMs,
        existing: workingExisting,
        initialStartMs: workingDraft.startMs,
        initialEndMs: workingDraft.endMs,
        initialColorValue: workingDraft.colorValue,
        initialTitle: workingDraft.title,
        initialSubtitle: workingDraft.subtitle,
        initialDetails: workingDraft.details,
        otherScenes: [
          for (final scene in _song?.scenes ?? const <Scene>[])
            if (scene.id != workingExisting?.id) scene,
        ],
      );
      if (!mounted || result == null) return;

      if (result is SceneEditorDeleted) {
        if (workingExisting != null) {
          await _deleteScene(workingExisting.id);
        }
        return;
      }

      if (result is SceneEditorSaved) {
        await _upsertScene(
          draft: result.draft,
          existingId: workingExisting?.id,
        );
        return;
      }

      if (result is SceneEditorOpenDetails) {
        workingDraft = result.draft;
        final preview = Scene(
          id: workingExisting?.id ?? 'draft',
          songId: _song?.id ?? '',
          title: workingDraft.title.isEmpty ? 'Cena' : workingDraft.title,
          subtitle: workingDraft.subtitle,
          details: workingDraft.details,
          startMs: workingDraft.startMs,
          endMs: workingDraft.endMs,
          colorValue: workingDraft.colorValue,
        );
        final detailsResult = await showSceneDetailsSheet(
          context: context,
          scene: preview,
        );
        if (!mounted) return;

        if (detailsResult is SceneDetailsSaved) {
          final trimmed = detailsResult.details.trim();
          workingDraft = workingDraft.copyWith(
            details: trimmed.isEmpty ? null : trimmed,
          );
          if (workingExisting != null) {
            await _updateSceneDetails(
              workingExisting.copyWith(details: workingDraft.details),
              trimmed,
            );
            workingExisting = _song?.scenes
                .where((s) => s.id == workingExisting!.id)
                .firstOrNull;
          }
          // Reopen editor with updated details.
          continue;
        }

        if (detailsResult is SceneDetailsRequestEdit) {
          // Back to editor with current draft.
          continue;
        }

        // Details dismissed — return to editor with current draft.
        continue;
      }
    }
  }

  Future<void> _upsertScene({
    required SceneDraft draft,
    String? existingId,
  }) async {
    final song = _song;
    if (song == null) return;

    final scene = Scene(
      id: existingId ?? _uuid.v4(),
      songId: song.id,
      title: draft.title,
      subtitle: draft.subtitle,
      details: draft.details,
      startMs: draft.startMs,
      endMs: draft.endMs,
      colorValue: draft.colorValue,
      sortOrder: draft.startMs,
    );

    final nextScenes = [
      for (final current in song.scenes)
        if (current.id != scene.id) current,
      scene,
    ]..sort((a, b) => a.startMs.compareTo(b.startMs));

    try {
      validateScenesNoOverlap(nextScenes, durationMs: _durationMs);
    } on SceneValidationException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error')),
      );
      return;
    }

    final updated = song.copyWith(scenes: nextScenes);
    await ref.read(songsProvider.notifier).updateSong(updated);
    if (!mounted) return;
    setState(() {
      _song = updated;
      _selectedSceneId = scene.id;
    });
  }

  Future<void> _deleteScene(String sceneId) async {
    final song = _song;
    if (song == null) return;
    final updated = song.copyWith(
      scenes: song.scenes.where((s) => s.id != sceneId).toList(),
    );
    await ref.read(songsProvider.notifier).updateSong(updated);
    if (!mounted) return;
    setState(() {
      _song = updated;
      if (_selectedSceneId == sceneId) _selectedSceneId = null;
    });
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _durationSub?.cancel();
    _completionSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final song = _song;
    final selected = song?.scenes
        .where((s) => s.id == _selectedSceneId)
        .firstOrNull;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Voltar',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  const SizedBox(width: 4),
                  BpmControl(
                    bpm: song?.bpm ?? 120,
                    onChanged: _onBpmChanged,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      song?.title ?? 'Studio',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (selected != null)
                    IconButton(
                      tooltip: 'Editar cena',
                      onPressed: () => _openEditScene(selected),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  IconButton(
                    tooltip: 'Adicionar cena',
                    onPressed: _ready ? _openCreateScene : null,
                    icon: const Icon(Icons.add_box_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(child: _buildWaveArea(context)),
              const SizedBox(height: 8),
              PlaybackControls(
                isPlaying: _player.playerState.isPlaying,
                isReady: _ready,
                positionMs: _positionMs,
                durationMs: _durationMs,
                onPlayPause: _togglePlay,
                onStop: _stop,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWaveArea(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Text(
          _error!,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppTheme.muted),
        ),
      );
    }

    final scenes = _song?.scenes ?? const <Scene>[];

    return LayoutBuilder(
      builder: (context, constraints) {
        const laneHeight = 48.0;
        const gap = 10.0;
        const pad = 12.0;
        final availableWidth = constraints.maxWidth - (pad * 2);
        final samples = sampleCountForWidth(
          width: availableWidth,
          spacing: _waveStyle.spacing,
        );
        final trackWidth = waveformContentWidth(
          sampleCount: samples,
          spacing: _waveStyle.spacing,
        );

        final needsSync = samples > 0 &&
            (_syncedTrackWidth != trackWidth ||
                _waveformData.length != samples);
        if (needsSync) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _syncWaveformToTrackWidth(availableWidth);
          });
        }

        final displayWaves = _waveformData.length == samples
            ? _waveformData
            : resampleWaveform(_sourceWaveform, samples);

        return Container(
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          decoration: BoxDecoration(
            color: AppTheme.stage,
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.all(pad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: trackWidth,
                height: laneHeight,
                child: SceneLane(
                  scenes: scenes,
                  durationMs: _durationMs,
                  selectedSceneId: _selectedSceneId,
                  onSceneTap: _onSceneTap,
                  onSceneLongPress: _onSceneLongPress,
                ),
              ),
              const SizedBox(height: gap),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: LayoutBuilder(
                    builder: (context, waveConstraints) {
                      final waveHeight = waveConstraints.maxHeight;
                      return SizedBox(
                        width: trackWidth,
                        height: waveHeight,
                        child: AudioFileWaveforms(
                          size: Size(trackWidth, waveHeight),
                          playerController: _player,
                          waveformData: displayWaves,
                          continuousWaveform: false,
                          waveformType: WaveformType.fitWidth,
                          enableSeekGesture: true,
                          playerWaveStyle: _waveStyle,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
