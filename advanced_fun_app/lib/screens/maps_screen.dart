import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Interactive OpenStreetMap screen with GPS centering and custom tap markers.
class MapsScreen extends StatefulWidget {
  const MapsScreen({
    super.key,
    required this.sharedPosition,
    required this.onPositionUpdated,
  });

  final Position? sharedPosition;
  final ValueChanged<Position> onPositionUpdated;

  @override
  State<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends State<MapsScreen> {
  static const LatLng _defaultCenter = LatLng(33.5731, -7.5898);

  final MapController _mapController = MapController();
  final List<LatLng> _customMarkers = [];
  double _zoom = 13.0;
  bool _locating = false;
  LatLng? _gpsPoint;

  @override
  void initState() {
    super.initState();
    if (widget.sharedPosition != null) {
      _gpsPoint = LatLng(
        widget.sharedPosition!.latitude,
        widget.sharedPosition!.longitude,
      );
    }
  }

  LatLng get _initialCenter => _gpsPoint ?? _defaultCenter;

  Future<void> _centerOnMyLocation() async {
    setState(() => _locating = true);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        _showMessage('Activez le service GPS pour centrer la carte.');
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showMessage('Permission de localisation refusée.');
        return;
      }

      final pos = await Geolocator.getCurrentPosition();
      final point = LatLng(pos.latitude, pos.longitude);
      if (!mounted) return;

      setState(() {
        _gpsPoint = point;
        _zoom = 15.0;
      });
      widget.onPositionUpdated(pos);
      _mapController.move(point, _zoom);
    } catch (e) {
      _showMessage('Impossible de récupérer la position : $e');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _changeZoom(double delta) {
    final nextZoom = (_zoom + delta).clamp(3.0, 18.0);
    setState(() => _zoom = nextZoom);
    _mapController.move(_mapController.camera.center, nextZoom);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final markers = <Marker>[
      if (_gpsPoint != null)
        Marker(
          point: _gpsPoint!,
          width: 44,
          height: 44,
          child: const Icon(
            Icons.my_location_rounded,
            color: Colors.blue,
            size: 32,
          ),
        ),
      ..._customMarkers.map(
        (pt) => Marker(
          point: pt,
          width: 40,
          height: 40,
          child: const Icon(
            Icons.location_on_rounded,
            color: Colors.red,
            size: 36,
          ),
        ),
      ),
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Appuyez sur la carte pour poser un marqueur (${_customMarkers.length})',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (_customMarkers.isNotEmpty)
                TextButton.icon(
                  onPressed: () => setState(_customMarkers.clear),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Effacer'),
                ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _initialCenter,
                      initialZoom: _zoom,
                      onTap: (_, latLng) {
                        setState(() => _customMarkers.add(latLng));
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.mehdi.advanced_fun_app',
                      ),
                      MarkerLayer(markers: markers),
                    ],
                  ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Column(
                      children: [
                        FloatingActionButton.small(
                          heroTag: 'map_zoom_in',
                          onPressed: () => _changeZoom(1),
                          child: const Icon(Icons.add_rounded),
                        ),
                        const SizedBox(height: 8),
                        FloatingActionButton.small(
                          heroTag: 'map_zoom_out',
                          onPressed: () => _changeZoom(-1),
                          child: const Icon(Icons.remove_rounded),
                        ),
                        const SizedBox(height: 8),
                        FloatingActionButton(
                          heroTag: 'map_my_location',
                          onPressed: _locating ? null : _centerOnMyLocation,
                          child: _locating
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.my_location_rounded),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: Card(
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: Text(
                          _gpsPoint != null
                              ? 'GPS : ${_gpsPoint!.latitude.toStringAsFixed(4)}, ${_gpsPoint!.longitude.toStringAsFixed(4)}'
                              : 'Centre : ${_initialCenter.latitude.toStringAsFixed(4)}, ${_initialCenter.longitude.toStringAsFixed(4)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
