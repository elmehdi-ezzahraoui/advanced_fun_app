import 'package:flutter/material.dart';

import '../models/app_feature.dart';

/// Navigation drawer matching the whiteboard sketch:
/// Circular avatar header + Micro, Camera, GPS, Maps, BT, NFC.
class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    required this.currentSection,
    required this.onSelectSection,
  });

  final AppSection currentSection;
  final ValueChanged<AppSection> onSelectSection;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Drawer(
      child: Column(
        children: [
          InkWell(
            onTap: () {
              Navigator.of(context).pop();
              onSelectSection(AppSection.home);
            },
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 20,
                bottom: 20,
                left: 20,
                right: 20,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    colorScheme.primary,
                    colorScheme.primaryContainer,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: colorScheme.onPrimary,
                    child: Icon(
                      Icons.person_rounded,
                      size: 38,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Mehdi',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colorScheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Fonctionnalités Avancées',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onPrimary.withValues(alpha: 0.88),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                ...appFeatures.map((feature) {
                  final selected = currentSection == feature.section;
                  return ListTile(
                    leading: Icon(
                      feature.icon,
                      color: selected ? feature.color : null,
                    ),
                    title: Text(
                      feature.title,
                      style: TextStyle(
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      feature.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    selected: selected,
                    selectedTileColor: feature.color.withValues(alpha: 0.10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 2,
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      onSelectSection(feature.section);
                    },
                  );
                }),
                const Divider(height: 24, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.home_rounded),
                  title: const Text('Accueil'),
                  selected: currentSection == AppSection.home,
                  onTap: () {
                    Navigator.of(context).pop();
                    onSelectSection(AppSection.home);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
