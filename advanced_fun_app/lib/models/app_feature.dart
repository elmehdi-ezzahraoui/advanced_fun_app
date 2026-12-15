import 'package:flutter/material.dart';

/// Represents the available sections in the application.
enum AppSection {
  home,
  micro,
  camera,
  gps,
  maps,
  bt,
  nfc,
}

/// Metadata describing each advanced feature shown in the Drawer and Dashboard.
class FeatureMeta {
  const FeatureMeta({
    required this.section,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.bnbIndex,
  });

  final AppSection section;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final int bnbIndex;
}

/// Ordered list matching the whiteboard menu: Micro, Camera, GPS, Maps, BT, NFC.
const List<FeatureMeta> appFeatures = [
  FeatureMeta(
    section: AppSection.micro,
    title: 'Micro',
    subtitle: 'Enregistrement audio & niveau sonore',
    icon: Icons.mic_rounded,
    color: Color(0xFFE53935),
    bnbIndex: 1,
  ),
  FeatureMeta(
    section: AppSection.camera,
    title: 'Camera',
    subtitle: 'Aperçu direct, capture photo & flash',
    icon: Icons.camera_alt_rounded,
    color: Color(0xFF8E24AA),
    bnbIndex: 1,
  ),
  FeatureMeta(
    section: AppSection.gps,
    title: 'GPS',
    subtitle: 'Coordonnées, altitude, précision & suivi',
    icon: Icons.gps_fixed_rounded,
    color: Color(0xFF00897B),
    bnbIndex: 2,
  ),
  FeatureMeta(
    section: AppSection.maps,
    title: 'Maps',
    subtitle: 'Carte interactive & marqueurs GPS',
    icon: Icons.map_rounded,
    color: Color(0xFF1E88E5),
    bnbIndex: 2,
  ),
  FeatureMeta(
    section: AppSection.bt,
    title: 'BT',
    subtitle: 'Scan & connexion Bluetooth Low Energy',
    icon: Icons.bluetooth_rounded,
    color: Color(0xFF3949AB),
    bnbIndex: 3,
  ),
  FeatureMeta(
    section: AppSection.nfc,
    title: 'NFC',
    subtitle: 'Lecture de tags & messages NDEF',
    icon: Icons.nfc_rounded,
    color: Color(0xFFFB8C00),
    bnbIndex: 3,
  ),
];

/// Returns metadata for a given [AppSection] feature.
FeatureMeta featureMetaFor(AppSection section) {
  return appFeatures.firstWhere(
    (f) => f.section == section,
    orElse: () => appFeatures.first,
  );
}

/// Maps any [AppSection] to one of the 4 BottomNavigationBar indices.
int bnbIndexForSection(AppSection section) {
  if (section == AppSection.home) return 0;
  return featureMetaFor(section).bnbIndex;
}
