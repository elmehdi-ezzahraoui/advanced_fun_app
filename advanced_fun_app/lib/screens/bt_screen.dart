import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../widgets/feature_shared_widgets.dart';

/// Screen for Bluetooth Low Energy (BLE) adapter status, scanning, and device connection.
class BtScreen extends StatefulWidget {
  const BtScreen({super.key});

  @override
  State<BtScreen> createState() => _BtScreenState();
}

class _BtScreenState extends State<BtScreen> {
  bool _supported = true;
  BluetoothAdapterState _adapterState = BluetoothAdapterState.unknown;
  bool _isScanning = false;
  List<ScanResult> _results = const [];
  String? _errorMessage;

  final Set<String> _connectingIds = {};
  final Map<String, int> _serviceCounts = {};

  StreamSubscription<BluetoothAdapterState>? _adapterSub;
  StreamSubscription<bool>? _scanningSub;
  StreamSubscription<List<ScanResult>>? _resultsSub;

  @override
  void initState() {
    super.initState();
    _initBluetooth();
  }

  @override
  void dispose() {
    _adapterSub?.cancel();
    _scanningSub?.cancel();
    _resultsSub?.cancel();
    if (_isScanning) {
      FlutterBluePlus.stopScan().catchError((_) {});
    }
    super.dispose();
  }

  Future<void> _initBluetooth() async {
    try {
      final supported = await FlutterBluePlus.isSupported;
      if (!mounted) return;
      setState(() => _supported = supported);
      if (!supported) {
        setState(() {
          _errorMessage = 'Bluetooth Low Energy non supporté sur cet appareil.';
        });
        return;
      }

      _adapterSub = FlutterBluePlus.adapterState.listen((state) {
        if (mounted) setState(() => _adapterState = state);
      });
      _scanningSub = FlutterBluePlus.isScanning.listen((scanning) {
        if (mounted) setState(() => _isScanning = scanning);
      });
      _resultsSub = FlutterBluePlus.scanResults.listen(
        (results) {
          if (!mounted) return;
          final sorted = List<ScanResult>.from(results)
            ..sort((a, b) => b.rssi.compareTo(a.rssi));
          setState(() => _results = sorted);
        },
        onError: (Object error) {
          if (mounted) {
            setState(() => _errorMessage = 'Erreur scan Bluetooth : $error');
          }
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _supported = false;
          _errorMessage = 'Bluetooth indisponible : $e';
        });
      }
    }
  }

  Future<bool> _ensureBtPermissions() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final statuses = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.locationWhenInUse,
      ].request();

      final denied = statuses[Permission.bluetoothScan]?.isDenied == true ||
          statuses[Permission.bluetoothScan]?.isPermanentlyDenied == true;
      if (denied) {
        setState(() {
          _errorMessage =
              'Permissions Bluetooth requises pour scanner les appareils.';
        });
        return false;
      }
    }
    return true;
  }

  Future<void> _toggleScan() async {
    setState(() => _errorMessage = null);
    if (!_supported) return;

    try {
      if (_isScanning) {
        await FlutterBluePlus.stopScan();
        return;
      }

      final allowed = await _ensureBtPermissions();
      if (!allowed) return;

      if (_adapterState != BluetoothAdapterState.on &&
          !kIsWeb &&
          defaultTargetPlatform == TargetPlatform.android) {
        try {
          await FlutterBluePlus.turnOn();
        } catch (_) {
          // User may turn Bluetooth on manually.
        }
      }

      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 12));
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Impossible de scanner : $e');
      }
    }
  }

  Future<void> _toggleConnection(BluetoothDevice device) async {
    final id = device.remoteId.str;
    setState(() {
      _connectingIds.add(id);
      _errorMessage = null;
    });

    try {
      if (device.isConnected) {
        await device.disconnect();
        if (mounted) {
          setState(() => _serviceCounts.remove(id));
        }
      } else {
        await device.connect(
          license: License.nonprofit,
          timeout: const Duration(seconds: 15),
        );
        final services = await device.discoverServices();
        if (mounted) {
          setState(() => _serviceCounts[id] = services.length);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Erreur connexion BLE ($id) : $e');
      }
    } finally {
      if (mounted) {
        setState(() => _connectingIds.remove(id));
      }
    }
  }

  String _adapterLabel(BluetoothAdapterState state) {
    return switch (state) {
      BluetoothAdapterState.on => 'Activé',
      BluetoothAdapterState.off => 'Désactivé',
      BluetoothAdapterState.unauthorized => 'Non autorisé',
      BluetoothAdapterState.unavailable => 'Indisponible',
      BluetoothAdapterState.turningOn => 'Activation...',
      BluetoothAdapterState.turningOff => 'Désactivation...',
      BluetoothAdapterState.unknown => 'Inconnu',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final btOn = _adapterState == BluetoothAdapterState.on;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_errorMessage != null) ...[
          StatusBanner(
            icon: Icons.bluetooth_disabled_rounded,
            title: 'Bluetooth',
            message: _errorMessage!,
            color: theme.colorScheme.error,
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
                      backgroundColor: Colors.indigo.withValues(alpha: 0.14),
                      child: Icon(
                        btOn
                            ? Icons.bluetooth_connected_rounded
                            : Icons.bluetooth_rounded,
                        color: Colors.indigo,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Adaptateur Bluetooth LE',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'État : ${_adapterLabel(_adapterState)} • ${_results.length} appareil(s)',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: btOn
                                  ? Colors.green
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _supported ? _toggleScan : null,
                    icon: _isScanning
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.bluetooth_searching_rounded),
                    label: Text(
                      _isScanning
                          ? 'Arrêter le scan'
                          : 'Scanner les appareils BLE',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (_results.isEmpty)
          StatusBanner(
            icon: Icons.radar_rounded,
            title: _isScanning ? 'Recherche en cours...' : 'Aucun appareil',
            message: _isScanning
                ? 'Détection des périphériques Bluetooth Low Energy à proximité.'
                : 'Lancez un scan pour découvrir les appareils BLE environnants.',
            color: theme.colorScheme.primary,
          )
        else
          ..._results.map((result) {
            final device = result.device;
            final id = device.remoteId.str;
            final name = device.platformName.isNotEmpty
                ? device.platformName
                : (result.advertisementData.advName.isNotEmpty
                    ? result.advertisementData.advName
                    : 'Appareil inconnu');
            final isConnecting = _connectingIds.contains(id);
            final connected = device.isConnected;
            final serviceCount = _serviceCounts[id];

            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: (connected ? Colors.green : Colors.indigo)
                      .withValues(alpha: 0.12),
                  child: Icon(
                    connected
                        ? Icons.bluetooth_connected_rounded
                        : Icons.devices_rounded,
                    color: connected ? Colors.green : Colors.indigo,
                  ),
                ),
                title: Text(
                  name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '$id • ${result.rssi} dBm${serviceCount != null ? ' • $serviceCount services' : ''}',
                ),
                trailing: isConnecting
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : FilledButton.tonal(
                        onPressed: () => _toggleConnection(device),
                        child: Text(connected ? 'Déconnecter' : 'Connecter'),
                      ),
              ),
            );
          }),
      ],
    );
  }
}
