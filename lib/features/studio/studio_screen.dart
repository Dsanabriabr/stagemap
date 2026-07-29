import 'dart:async';
import 'dart:io';

import 'package:audio_waveforms/audio_waveforms.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:stagemap/core/theme/app_theme.dart';
import 'package:stagemap/data/models/scene.dart';
import 'package:stagemap/data/models/scene_validation.dart';
import 'package:stagemap/data/models/song.dart';
import 'package:stagemap/features/library/providers/library_providers.dart';
import 'package:stagemap/features/studio/scene_geometry.dart';
import 'package:stagemap/features/studio/widgets/bpm_control.dart';
import 'package:stagemap/features/studio/widgets/playback_controls.dart';
import 'package:stagemap/features/studio/widgets/scene_editor_sheet.dart';
import 'package:stagemap/features/studio/widgets/scene_lane.dart';
import 'package:uuid/uuid.dart';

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
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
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
      await _player.preparePlayer(
        path: song.localAudioPath,
        shouldExtractWaveform: false,
      );
      await _player.setFinishMode(finishMode: FinishMode.pause);

      final maxDuration = _player.maxDuration;
      final durationMs = maxDuration > 0 ? maxDuration : song.durationMs;

      List<double> sourceWaves = song.waveformSamples;
      if (sourceWaves.isEmpty) {
        // Dense extract; layout sync resamples to the visible track width.
        sourceWaves = await _player.waveformExtraction.extractWaveformData(
          path: song.localAudioPath,
          noOfSamples: 400,
        );
      }

      final needsPersist = durationMs != song.durationMs ||
          (song.waveformSamples.isEmpty && sourceWaves.isNotEmpty);

      if (needsPersist) {
        final updated = song.copyWith(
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
        _error = 'Falha ao preparar áudio: $error';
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

    final result = await showSceneEditorSheet(
      context: context,
      durationMs: _durationMs,
      initialStartMs: suggestion.startMs,
      initialEndMs: suggestion.endMs,
      initialColorValue: suggestion.colorValue,
    );
    if (result is! SceneEditorSaved || !mounted) return;
    await _upsertScene(draft: result.draft);
  }

  Future<void> _openEditScene(Scene scene) async {
    final song = _song;
    if (song == null || !_ready) return;

    final result = await showSceneEditorSheet(
      context: context,
      durationMs: _durationMs,
      existing: scene,
      initialStartMs: scene.startMs,
      initialEndMs: scene.endMs,
      initialColorValue: scene.colorValue,
    );
    if (!mounted || result == null) return;

    if (result is SceneEditorDeleted) {
      await _deleteScene(scene.id);
      return;
    }
    if (result is SceneEditorSaved) {
      await _upsertScene(draft: result.draft, existingId: scene.id);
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
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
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
                  onSceneTap: _seekToScene,
                  onSceneLongPress: _openEditScene,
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
