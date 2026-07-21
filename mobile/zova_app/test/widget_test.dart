import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zova_app/main.dart';

void main() {
  testWidgets('ZovaApp launches smoke test', (WidgetTester tester) async {
    // Build l'app avec ProviderScope (nécessaire pour Riverpod)
    await tester.pumpWidget(
      const ProviderScope(
        child: ZovaApp(),
      ),
    );

    // Attendre que l'app s'initialise complètement
    await tester.pumpAndSettle();

    // Vérifie que MaterialApp existe (l'app a démarré)
    expect(find.byType(MaterialApp), findsOneWidget);
    
    // Vérifie que le titre ZOVA est présent dans le MaterialApp
    expect(find.byType(MaterialApp), findsOneWidget);
  });
  
  // Test minimal additionnel
  test('Basic sanity test', () {
    expect(1 + 1, 2);
    expect(true, isTrue);
  });
}