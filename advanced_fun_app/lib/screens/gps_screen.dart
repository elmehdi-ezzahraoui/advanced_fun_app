import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../widgets/feature_shared_widgets.dart';

/// Screen for GPS location services: single fix and continuous live tracking.
class GpsScreen extends StatefulWidget {
  const GpsScreen({
    super.key,
    required this.initialPosition,
    required this.onPositionUpdated,
    required this.onOpenMaps,
  });

  final Position? initialPosition;
  final ValueChanged<Position> onPositionUpdated;
  final VoidCallback onOpenMaps;

  @override
  State<GpsScreen> createState() => _GpsScreenState();
}

class _GpsScreenState extends State<GpsScreen> {
  Position? _position;
  bool _isLoading = false;
  bool _isTracking = false;
  String? _errorMessage;
  StreamSubscription<Position>? _positionSub;

  @override
  void initState() {
    super.initState();
    _position = widget.initialPosition;
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    super.dispose();
  }

  Future<bool> _ensureLocationPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() {
        _errorMessage =
            'Le service de localisation (GPS) est désactivé sur l\'appareil.';
      });
      return false;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      setState(() => _errorMessage = 'Permission de localisation refusée.');
      return false;
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() {
        _errorMessage =
            'Permission de localisation refusée définitivement. Ouvrez les paramètres.';
      });
      return false;
    }

    return true;
  }

  Future<void> _getCurrentPosition() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final allowed = await _ensureLocationPermission();
      if (!allowed) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;
      setState(() {
        _position = pos;
        _isLoading = false;
      });
      widget.onPositionUpdated(pos);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Erreur GPS : $e';
        });
      }
    }
  }

  Future<void> _toggleLiveTracking() async {
    if (_isTracking) {
      await _positionSub?.cancel();
      _positionSub = null;
      if (mounted) setState(() => _isTracking = false);
      return;
    }

    setState(() => _errorMessage = null);
    try {
      final allowed = await _ensureLocationPermission();
      if (!allowed) return;

      _positionSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,
        ),
      ).listen(
        (pos) {
          if (!mounted) return;
          setState(() => _position = pos);
          widget.onPositionUpdated(pos);
        },
        onError: (Object error) {
          if (mounted) {
            setState(() {
              _isTracking = false;
              _errorMessage = 'Erreur suivi GPS : $error';
            });
          }
        },
      );

      setState(() => _isTracking = true);
    } catch (e) {
      setState(() => _errorMessage = 'Impossible de démarrer le suivi : $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pos = _position;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_errorMessage != null) ...[
          StatusBanner(
            icon: Icons.gps_off_rounded,
            title: 'Localisation GPS',
            message: _errorMessage!,
            color: theme.colorScheme.error,
            actionLabel: 'Paramètres GPS',
            onAction: Geolocator.openLocationSettings,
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
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.teal.withValues(alpha: 0.14),
                      child: const Icon(
                        Icons.gps_fixed_rounded,
                        color: Colors.teal,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Capteur GPS',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _isTracking
                                ? 'Suivi en direct actif'
                                : 'Position à la demande ou en continu',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: _isTracking
                                  ? Colors.teal
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: _isLoading ? null : _getCurrentPosition,
                      icon: _isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location_rounded),
                      label: const Text('Obtenir ma position'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: _toggleLiveTracking,
                      icon: Icon(
                        _isTracking
                            ? Icons.pause_circle_rounded
                            : Icons.play_circle_rounded,
                      ),
                      label: Text(
                        _isTracking ? 'Arrêter le suivi' : 'Suivi en direct',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (pos != null) ...[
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
                  Text(
                    'Coordonnées détectées',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  InfoMetricTile(
                    icon: Icons.south_america_rounded,
                    label: 'Latitude',
                    value: pos.latitude.toStringAsFixed(6),
                  ),
                  InfoMetricTile(
                    icon: Icons.public_rounded,
                    label: 'Longitude',
                    value: pos.longitude.toStringAsFixed(6),
                  ),
                  InfoMetricTile(
                    icon: Icons.terrain_rounded,
                    label: 'Altitude',
                    value: '${pos.altitude.toStringAsFixed(1)} m',
                  ),
                  InfoMetricTile(
                    icon: Icons.radar_rounded,
                    label: 'Précision',
                    value: '± ${pos.accuracy.toStringAsFixed(1)} m',
                  ),
                  InfoMetricTile(
                    icon: Icons.speed_rounded,
                    label: 'Vitesse',
                    value:
                        '${(pos.speed * 3.6).toStringAsFixed(1)} km/h (${pos.speed.toStringAsFixed(1)} m/s)',
                  ),
                  InfoMetricTile(
                    icon: Icons.explore_rounded,
                    label: 'Direction',
                    value: '${pos.heading.toStringAsFixed(0)}°',
                  ),
                  InfoMetricTile(
                    icon: Icons.schedule_rounded,
                    label: 'Horodatage',
                    value: pos.timestamp.toLocal().toString().split('.').first,
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: widget.onOpenMaps,
                      icon: const Icon(Icons.map_rounded),
                      label: const Text('Afficher sur Maps'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ] else
          StatusBanner(
            icon: Icons.location_searching_rounded,
            title: 'Aucune position acquise',
            message:
                'Appuyez sur "Obtenir ma position" ou activez le suivi en direct.',
            color: theme.colorScheme.primary,
          ),
      ],
    );
  }
}
