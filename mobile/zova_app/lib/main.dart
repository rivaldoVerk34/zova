import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'core/services/push_notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Initialiser Firebase
  if (!kIsWeb) await Firebase.initializeApp();

  // Initialiser Push Notifications (Android/iOS uniquement)
  if (!kIsWeb) {
    await PushNotificationService.initialize();
  }

  runApp(const ProviderScope(child: ZovaApp()));
}

class ZovaApp extends ConsumerWidget {
  const ZovaApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title:                      'ZOVA',
      debugShowCheckedModeBanner: false,
      theme:                      ZovaTheme.light(),
      darkTheme:                  ZovaTheme.dark(),
      themeMode:                  ThemeMode.dark,
      routerConfig:               router,
    );
  }
}
