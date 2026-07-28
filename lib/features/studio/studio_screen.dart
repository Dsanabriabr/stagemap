import 'dart:async';
import 'dart:io';

import 'package:audio_waveforms/audio_waveforms.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:stagemap/core/theme/app_theme.dart';
import 'package:stagemap/data/models/song.dart';
import 'package:stagemap/features/library/providers/library_providers.dart';
import 'package:stagemap/features/studio/widgets/bpm_control.dart';
import 'package:stagemap/features/studio/widgets/playback_controls.dart';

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
  List<double> _waveformData = const [];
  int _positionMs = 0;
  int _durationMs = 0;
  bool _ready = false;
  bool _loading = true;
  String? _error;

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
      final width = WidgetsBinding
              .instance.platformDispatcher.views.first.physicalSize.width /
          WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;
      final samples = _waveStyle.getSamplesForWidth(width.clamp(320, 1200));

      final shouldExtract = song.waveformSamples.isEmpty;
      await _player.preparePlayer(
        path: song.localAudioPath,
        shouldExtractWaveform: false,
        noOfSamples: samples,
      );
      await _player.setFinishMode(finishMode: FinishMode.pause);

      final maxDuration = _player.maxDuration;
      List<double> waves = song.waveformSamples;
      if (shouldExtract) {
        waves = await _player.waveformExtraction.extractWaveformData(
          path: song.localAudioPath,
          noOfSamples: samples,
        );
      }

      final durationMs = maxDuration > 0 ? maxDuration : song.durationMs;
      final needsPersist = durationMs != song.durationMs ||
          (shouldExtract && waves.isNotEmpty);

      if (needsPersist) {
        final updated = song.copyWith(
          durationMs: durationMs,
          waveformSamples: waves.isNotEmpty ? waves : song.waveformSamples,
        );
        await ref.read(songsProvider.notifier).updateSong(updated);
        _song = updated;
      }

      if (!mounted) return;
      setState(() {
        _durationMs = durationMs;
        _waveformData = waves.isNotEmpty ? waves : song.waveformSamples;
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
                  // Placeholder for Phase 3 "add scene"
                  IconButton(
                    tooltip: 'Adicionar cena (em breve)',
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Mapeamento de cenas chega na próxima fase.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.layers_outlined),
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

    return LayoutBuilder(
      builder: (context, constraints) {
        return Container(
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          decoration: BoxDecoration(
            color: AppTheme.stage,
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          child: AudioFileWaveforms(
            size: Size(constraints.maxWidth - 24, constraints.maxHeight - 32),
            playerController: _player,
            waveformData: _waveformData,
            continuousWaveform: _waveformData.isEmpty,
            waveformType: WaveformType.fitWidth,
            enableSeekGesture: true,
            playerWaveStyle: _waveStyle,
          ),
        );
      },
    );
  }
}
