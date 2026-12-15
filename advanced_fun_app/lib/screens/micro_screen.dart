import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../widgets/feature_shared_widgets.dart';

/// Screen for Microphone recording, live amplitude monitoring, and audio playback.
class MicroScreen extends StatefulWidget {
  const MicroScreen({super.key});

  @override
  State<MicroScreen> createState() => _MicroScreenState();
}

class _MicroScreenState extends State<MicroScreen> {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();

  bool _isRecording = false;
  bool _isPaused = false;
  bool _isPlaying = false;
  String? _recordedPath;
  String? _errorMessage;

  Duration _recordDuration = Duration.zero;
  Timer? _recordTimer;
  double _amplitudeDb = -60.0;
  StreamSubscription<Amplitude>? _amplitudeSub;

  Duration _playbackPosition = Duration.zero;
  Duration _playbackDuration = Duration.zero;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;
  StreamSubscription<void>? _completeSub;

  @override
  void initState() {
    super.initState();
    _posSub = _player.onPositionChanged.listen((pos) {
      if (mounted) setState(() => _playbackPosition = pos);
    });
    _durSub = _player.onDurationChanged.listen((dur) {
      if (mounted) setState(() => _playbackDuration = dur);
    });
    _completeSub = _player.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _isPlaying = false;
          _playbackPosition = Duration.zero;
        });
      }
    });
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _amplitudeSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _completeSub?.cancel();
    _recorder.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<bool> _ensureMicPermission() async {
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      final status = await Permission.microphone.request();
      if (!status.isGranted) {
        setState(() {
          _errorMessage = status.isPermanentlyDenied
              ? 'Permission microphone refusée définitivement. Activez-la dans les paramètres.'
              : 'Permission microphone refusée.';
        });
        return false;
      }
    }
    return await _recorder.hasPermission();
  }

  Future<void> _startRecording() async {
    setState(() => _errorMessage = null);
    try {
      final allowed = await _ensureMicPermission();
      if (!allowed) return;

      if (_isPlaying) {
        await _player.stop();
        setState(() => _isPlaying = false);
      }

      String path = 'recording.m4a';
      if (!kIsWeb) {
        final dir = await getTemporaryDirectory();
        final ts = DateTime.now().millisecondsSinceEpoch;
        path = '${dir.path}/audio_$ts.m4a';
      }

      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path,
      );

      _recordTimer?.cancel();
      _recordDuration = Duration.zero;
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted && !_isPaused) {
          setState(() => _recordDuration += const Duration(seconds: 1));
        }
      });

      _amplitudeSub?.cancel();
      _amplitudeSub = _recorder
          .onAmplitudeChanged(const Duration(milliseconds: 120))
          .listen((amp) {
        if (mounted) {
          setState(() => _amplitudeDb = amp.current.clamp(-60.0, 0.0));
        }
      });

      setState(() {
        _isRecording = true;
        _isPaused = false;
      });
    } catch (e) {
      setState(() => _errorMessage = 'Impossible de démarrer l\'enregistrement : $e');
    }
  }

  Future<void> _togglePauseRecording() async {
    try {
      if (_isPaused) {
        await _recorder.resume();
        setState(() => _isPaused = false);
      } else {
        await _recorder.pause();
        setState(() => _isPaused = true);
      }
    } catch (e) {
      setState(() => _errorMessage = 'Erreur pause/reprise : $e');
    }
  }

  Future<void> _stopRecording() async {
    try {
      _recordTimer?.cancel();
      _amplitudeSub?.cancel();
      final path = await _recorder.stop();
      setState(() {
        _isRecording = false;
        _isPaused = false;
        _amplitudeDb = -60.0;
        if (path != null && path.isNotEmpty) {
          _recordedPath = path;
          _playbackPosition = Duration.zero;
        }
      });
    } catch (e) {
      setState(() => _errorMessage = 'Erreur lors de l\'arrêt : $e');
    }
  }

  Future<void> _togglePlayback() async {
    final path = _recordedPath;
    if (path == null) return;
    setState(() => _errorMessage = null);

    try {
      if (_isPlaying) {
        await _player.pause();
        setState(() => _isPlaying = false);
      } else {
        final Source source =
            kIsWeb ? UrlSource(path) : DeviceFileSource(path);
        await _player.play(source);
        setState(() => _isPlaying = true);
      }
    } catch (e) {
      setState(() => _errorMessage = 'Erreur de lecture audio : $e');
    }
  }

  Future<void> _stopPlayback() async {
    await _player.stop();
    if (mounted) {
      setState(() {
        _isPlaying = false;
        _playbackPosition = Duration.zero;
      });
    }
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final normalizedLevel = ((_amplitudeDb + 60.0) / 60.0).clamp(0.0, 1.0);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_errorMessage != null) ...[
          StatusBanner(
            icon: Icons.error_outline_rounded,
            title: 'Microphone',
            message: _errorMessage!,
            color: theme.colorScheme.error,
            actionLabel: 'Paramètres',
            onAction: openAppSettings,
          ),
          const SizedBox(height: 12),
        ],
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 42,
                  backgroundColor: (_isRecording
                          ? Colors.red
                          : theme.colorScheme.primary)
                      .withValues(alpha: 0.12),
                  child: Icon(
                    _isRecording ? Icons.mic_rounded : Icons.mic_none_rounded,
                    size: 44,
                    color:
                        _isRecording ? Colors.red : theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  _formatDuration(_recordDuration),
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _isRecording
                      ? (_isPaused
                          ? 'Enregistrement en pause'
                          : 'Enregistrement en cours...')
                      : 'Prêt à enregistrer',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _isRecording && !_isPaused ? normalizedLevel : 0,
                    minHeight: 12,
                    color: normalizedLevel > 0.75 ? Colors.red : Colors.teal,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Niveau : ${_amplitudeDb.toStringAsFixed(1)} dBFS',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    if (!_isRecording)
                      FilledButton.icon(
                        onPressed: _startRecording,
                        icon: const Icon(Icons.fiber_manual_record_rounded),
                        label: const Text('Enregistrer'),
                      )
                    else ...[
                      FilledButton.tonalIcon(
                        onPressed: _togglePauseRecording,
                        icon: Icon(
                          _isPaused
                              ? Icons.play_arrow_rounded
                              : Icons.pause_rounded,
                        ),
                        label: Text(_isPaused ? 'Reprendre' : 'Pause'),
                      ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _stopRecording,
                        icon: const Icon(Icons.stop_rounded),
                        label: const Text('Arrêter'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_recordedPath != null) ...[
          const SizedBox(height: 16),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.audiotrack_rounded),
                      const SizedBox(width: 8),
                      Text(
                        'Dernier enregistrement',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _recordedPath!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: _playbackDuration.inMilliseconds > 0
                        ? (_playbackPosition.inMilliseconds /
                                _playbackDuration.inMilliseconds)
                            .clamp(0.0, 1.0)
                        : 0,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatDuration(_playbackPosition),
                        style: theme.textTheme.bodySmall,
                      ),
                      Text(
                        _formatDuration(_playbackDuration),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: _togglePlayback,
                        icon: Icon(
                          _isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                        label: Text(_isPlaying ? 'Pause' : 'Écouter'),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: _isPlaying ? _stopPlayback : null,
                        icon: const Icon(Icons.stop_rounded),
                        label: const Text('Stop'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
