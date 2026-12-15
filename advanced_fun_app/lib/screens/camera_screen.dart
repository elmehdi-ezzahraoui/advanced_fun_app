import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../widgets/feature_shared_widgets.dart';

/// Screen for live Camera preview, lens switching, flash toggle, and photo capture.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  List<CameraDescription> _cameras = const [];
  CameraController? _controller;
  int _selectedCameraIndex = 0;
  FlashMode _flashMode = FlashMode.off;
  bool _flashSupported = true;

  bool _isInitializing = false;
  bool _isCapturing = false;
  XFile? _lastPhoto;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _initCamera([int cameraIndex = 0]) async {
    setState(() {
      _isInitializing = true;
      _errorMessage = null;
    });

    try {
      if (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)) {
        final status = await Permission.camera.request();
        if (!status.isGranted) {
          setState(() {
            _isInitializing = false;
            _errorMessage = status.isPermanentlyDenied
                ? 'Permission caméra refusée définitivement. Activez-la dans les paramètres.'
                : 'Permission caméra requise pour afficher l\'aperçu.';
          });
          return;
        }
      }

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _isInitializing = false;
          _errorMessage = 'Aucune caméra détectée sur cet appareil.';
        });
        return;
      }

      final safeIndex = cameraIndex % cameras.length;
      final previous = _controller;
      _controller = null;
      await previous?.dispose();

      final controller = CameraController(
        cameras[safeIndex],
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();

      var flashSupported = true;
      try {
        await controller.setFlashMode(_flashMode);
      } catch (_) {
        flashSupported = false;
        _flashMode = FlashMode.off;
      }

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _cameras = cameras;
        _selectedCameraIndex = safeIndex;
        _controller = controller;
        _flashSupported = flashSupported;
        _isInitializing = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _errorMessage = 'Caméra indisponible : $e';
        });
      }
    }
  }

  Future<void> _capturePhoto() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _isCapturing) {
      return;
    }

    setState(() => _isCapturing = true);
    try {
      final file = await controller.takePicture();
      if (mounted) {
        setState(() {
          _lastPhoto = file;
          _isCapturing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCapturing = false;
          _errorMessage = 'Erreur lors de la capture : $e';
        });
      }
    }
  }

  Future<void> _cycleFlash() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    final next = switch (_flashMode) {
      FlashMode.off => FlashMode.auto,
      FlashMode.auto => FlashMode.torch,
      _ => FlashMode.off,
    };

    try {
      await controller.setFlashMode(next);
      if (mounted) setState(() => _flashMode = next);
    } catch (_) {
      if (mounted) {
        setState(() => _flashSupported = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Le mode flash/torche n\'est pas supporté par cette caméra.'),
          ),
        );
      }
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    await _initCamera(_selectedCameraIndex + 1);
  }

  void _showPhotoDialog(XFile photo) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: const Text('Photo capturée'),
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Flexible(
              child: kIsWeb
                  ? Image.network(photo.path, fit: BoxFit.contain)
                  : Image.file(File(photo.path), fit: BoxFit.contain),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                photo.path,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = _controller;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_errorMessage != null) ...[
          StatusBanner(
            icon: Icons.camera_alt_outlined,
            title: 'Caméra',
            message: _errorMessage!,
            color: theme.colorScheme.error,
            actionLabel: 'Réessayer',
            onAction: () => _initCamera(_selectedCameraIndex),
          ),
          const SizedBox(height: 12),
        ],
        Card(
          elevation: 0,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                height: 380,
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.4,
                ),
                child: _isInitializing
                    ? const Center(child: CircularProgressIndicator())
                    : (controller != null && controller.value.isInitialized)
                        ? Center(child: CameraPreview(controller))
                        : Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.no_photography_rounded,
                                  size: 48,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 8),
                                const Text('Aperçu caméra indisponible'),
                                const SizedBox(height: 10),
                                FilledButton.tonal(
                                  onPressed: () => _initCamera(),
                                  child: const Text('Activer la caméra'),
                                ),
                              ],
                            ),
                          ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton.filledTonal(
                      onPressed: (controller == null || !_flashSupported)
                          ? null
                          : _cycleFlash,
                      tooltip: _flashSupported ? 'Flash' : 'Flash non supporté',
                      icon: Icon(
                        switch (_flashMode) {
                          FlashMode.auto => Icons.flash_auto_rounded,
                          FlashMode.torch => Icons.flash_on_rounded,
                          _ => Icons.flash_off_rounded,
                        },
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: (controller != null &&
                              controller.value.isInitialized &&
                              !_isCapturing)
                          ? _capturePhoto
                          : null,
                      icon: const Icon(Icons.camera_rounded),
                      label: Text(_isCapturing ? 'Capture...' : 'Prendre photo'),
                    ),
                    IconButton.filledTonal(
                      onPressed: _cameras.length > 1 ? _switchCamera : null,
                      tooltip: 'Changer de caméra',
                      icon: const Icon(Icons.cameraswitch_rounded),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_lastPhoto != null) ...[
          const SizedBox(height: 16),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            child: ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: kIsWeb
                      ? Image.network(_lastPhoto!.path, fit: BoxFit.cover)
                      : Image.file(File(_lastPhoto!.path), fit: BoxFit.cover),
                ),
              ),
              title: const Text('Dernière photo prise'),
              subtitle: Text(
                _lastPhoto!.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.open_in_new_rounded),
              onTap: () => _showPhotoDialog(_lastPhoto!),
            ),
          ),
        ],
      ],
    );
  }
}
