import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:advanced_fun_app/main.dart';

void main() {
  testWidgets('Drawer and 4-item BottomNavigationBar navigate between features',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AdvancedFunApp());

    // Verify home dashboard and 4 BNB items.
    expect(find.text('Fonctionnalités Avancées sous Flutter'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsOneWidget);
    final bnb = tester.widget<BottomNavigationBar>(
      find.byType(BottomNavigationBar),
    );
    expect(bnb.items.length, 4);

    // Open Drawer and verify avatar + all 6 features from the whiteboard.
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    expect(find.byType(CircleAvatar), findsWidgets);
    for (final label in ['Micro', 'Camera', 'GPS', 'Maps', 'BT', 'NFC']) {
      expect(find.text(label), findsWidgets);
    }

    // Select NFC from Drawer.
    await tester.tap(find.descendant(
      of: find.byType(Drawer),
      matching: find.text('NFC'),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Lecteur NFC'), findsOneWidget);

    // Switch back to Accueil via BottomNavigationBar.
    await tester.tap(find.text('Accueil'));
    await tester.pumpAndSettle();
    expect(find.text('Fonctionnalités Avancées sous Flutter'), findsOneWidget);
  });
}
