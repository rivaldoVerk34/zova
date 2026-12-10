import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zova_app/core/i18n/app_localizations.dart';
import 'package:zova_app/core/utils/currency_formatter.dart';

void main() {
  group('CurrencyFormatter', () {
    test('formate XOF sans décimales avec FCFA', () {
      final out = CurrencyFormatter.format(9900, currencyCode: 'XOF');
      expect(out.contains('FCFA'), isTrue);
      expect(out.contains('9'), isTrue);
    });

    test('formate USD et EUR proprement', () {
      final usd = CurrencyFormatter.format(42.5, currencyCode: 'USD');
      final eur = CurrencyFormatter.format(100, currencyCode: 'EUR');
      expect(usd.contains('\$'), isTrue);
      expect(eur.contains('€'), isTrue);
    });
  });

  group('AppTranslations & AppLocaleScope', () {
    testWidgets('résout les traductions FR, EN et FON via AppLocaleScope', (tester) async {
      late String frHome;
      late String enHome;
      late String fonHome;

      await tester.pumpWidget(
        MaterialApp(
          home: Column(
            children: [
              AppLocaleScope(
                languageCode: 'fr',
                child: Builder(builder: (ctx) {
                  frHome = AppTranslations.text(ctx, 'nav_home');
                  return const SizedBox.shrink();
                }),
              ),
              AppLocaleScope(
                languageCode: 'en',
                child: Builder(builder: (ctx) {
                  enHome = AppTranslations.text(ctx, 'nav_home');
                  return const SizedBox.shrink();
                }),
              ),
              AppLocaleScope(
                languageCode: 'fon',
                child: Builder(builder: (ctx) {
                  fonHome = AppTranslations.text(ctx, 'nav_home');
                  return const SizedBox.shrink();
                }),
              ),
            ],
          ),
        ),
      );

      expect(frHome, 'Accueil');
      expect(enHome, 'Home');
      expect(fonHome, 'Xwe');
    });
  });
}
