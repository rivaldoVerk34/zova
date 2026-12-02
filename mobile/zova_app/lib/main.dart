import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'core/services/push_notification_service.dart';
import 'core/i18n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Initialiser Firebase & Push Notifications (Android/iOS uniquement)
  if (!kIsWeb) {
    try {
      await Firebase.initializeApp();
      await PushNotificationService.initialize();
    } catch (e) {
      debugPrint('⚠️ Initialisation Firebase / Notifications ignorée en local: $e');
    }
  }

  runApp(const ProviderScope(child: ZovaApp()));
}

class ZovaApp extends ConsumerWidget {
  const ZovaApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final currentLocale = ref.watch(localeProvider);

    final materialLocale = currentLocale.languageCode == 'fon'
        ? const Locale('fr')
        : currentLocale;

    return AppLocaleScope(
      languageCode: currentLocale.languageCode,
      child: MaterialApp.router(
        title:                      'ZOVA',
        debugShowCheckedModeBanner: false,
        theme:                      ZovaTheme.light(),
        darkTheme:                  ZovaTheme.dark(),
        themeMode:                  ThemeMode.dark,
        locale:                     materialLocale,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('fr'),
          Locale('en'),
          Locale('es'),
          Locale('ar'),
        ],
        routerConfig:               router,
      ),
    );
  }
}
