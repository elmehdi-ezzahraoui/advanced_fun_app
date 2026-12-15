import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'models/app_feature.dart';
import 'screens/bt_screen.dart';
import 'screens/camera_screen.dart';
import 'screens/gps_screen.dart';
import 'screens/home_screen.dart';
import 'screens/maps_screen.dart';
import 'screens/micro_screen.dart';
import 'screens/nfc_screen.dart';
import 'widgets/app_drawer.dart';

void main() {
  runApp(const AdvancedFunApp());
}

/// Root application widget for Fonctionnalités Avancées sous Flutter.
class AdvancedFunApp extends StatelessWidget {
  const AdvancedFunApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Advanced Fun App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E88E5)),
      ),
      home: const MainShell(),
    );
  }
}

/// Main navigation shell combining the Drawer (6 features) and 4-item BottomNavigationBar.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  AppSection _currentSection = AppSection.home;
  AppSection _lastMedia = AppSection.micro;
  AppSection _lastLocation = AppSection.gps;
  AppSection _lastWireless = AppSection.bt;
  Position? _sharedPosition;

  void _selectSection(AppSection section) {
    setState(() {
      _currentSection = section;
      switch (section) {
        case AppSection.micro:
        case AppSection.camera:
          _lastMedia = section;
        case AppSection.gps:
        case AppSection.maps:
          _lastLocation = section;
        case AppSection.bt:
        case AppSection.nfc:
          _lastWireless = section;
        case AppSection.home:
          break;
      }
    });
  }

  void _onBnbTap(int index) {
    switch (index) {
      case 0:
        _selectSection(AppSection.home);
      case 1:
        _selectSection(_lastMedia);
      case 2:
        _selectSection(_lastLocation);
      case 3:
        _selectSection(_lastWireless);
    }
  }

  String get _appBarTitle {
    if (_currentSection == AppSection.home) {
      return 'Advanced Fun App';
    }
    return featureMetaFor(_currentSection).title;
  }

  List<AppSection>? get _groupPair {
    return switch (_currentSection) {
      AppSection.micro || AppSection.camera => const [
          AppSection.micro,
          AppSection.camera,
        ],
      AppSection.gps || AppSection.maps => const [
          AppSection.gps,
          AppSection.maps,
        ],
      AppSection.bt || AppSection.nfc => const [
          AppSection.bt,
          AppSection.nfc,
        ],
      AppSection.home => null,
    };
  }

  Widget _buildBody() {
    return switch (_currentSection) {
      AppSection.home => HomeScreen(onSelectFeature: _selectSection),
      AppSection.micro => const MicroScreen(),
      AppSection.camera => const CameraScreen(),
      AppSection.gps => GpsScreen(
          initialPosition: _sharedPosition,
          onPositionUpdated: (pos) => _sharedPosition = pos,
          onOpenMaps: () => _selectSection(AppSection.maps),
        ),
      AppSection.maps => MapsScreen(
          sharedPosition: _sharedPosition,
          onPositionUpdated: (pos) => _sharedPosition = pos,
        ),
      AppSection.bt => const BtScreen(),
      AppSection.nfc => const NfcScreen(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final pair = _groupPair;

    return Scaffold(
      appBar: AppBar(
        title: Text(_appBarTitle),
        centerTitle: false,
        actions: [
          if (_currentSection != AppSection.home)
            IconButton(
              onPressed: () => _selectSection(AppSection.home),
              tooltip: 'Accueil',
              icon: const Icon(Icons.home_rounded),
            ),
        ],
      ),
      drawer: AppDrawer(
        currentSection: _currentSection,
        onSelectSection: _selectSection,
      ),
      body: Column(
        children: [
          if (pair != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<AppSection>(
                  segments: pair.map((sec) {
                    final meta = featureMetaFor(sec);
                    return ButtonSegment<AppSection>(
                      value: sec,
                      icon: Icon(meta.icon, size: 18),
                      label: Text(meta.title),
                    );
                  }).toList(),
                  selected: {_currentSection},
                  onSelectionChanged: (selection) {
                    if (selection.isNotEmpty) {
                      _selectSection(selection.first);
                    }
                  },
                ),
              ),
            ),
          Expanded(child: _buildBody()),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: bnbIndexForSection(_currentSection),
        onTap: _onBnbTap,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Accueil',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.perm_media_rounded),
            label: 'Média',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.location_on_rounded),
            label: 'Position',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.sensors_rounded),
            label: 'Sans fil',
          ),
        ],
      ),
    );
  }
}
