import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../api/zova_api.dart';

// Handler pour les messages en background (top-level function obligatoire)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('📬 Message background: ${message.messageId}');
}

class PushNotificationService {
  static final _messaging = FirebaseMessaging.instance;
  static final _localNotif = FlutterLocalNotificationsPlugin();

  static const _channelId   = 'zova_notifications';
  static const _channelName = 'ZOVA Notifications';
  static const _channelDesc = 'Notifications ZOVA — likes, commentaires, ventes';

  static Future<void> initialize() async {
    if (kIsWeb) return; // Push non supporté sur Web

    // Handler background
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Demander permissions
    final settings = await _messaging.requestPermission(
      alert: true, badge: true, sound: true,
      provisional: false,
    );
    debugPrint('🔔 Permission: ${settings.authorizationStatus}');
    if (settings.authorizationStatus == AuthorizationStatus.denied) return;

    // Canal Android
    const androidChannel = AndroidNotificationChannel(
      _channelId, _channelName,
      description: _channelDesc,
      importance: Importance.high,
    );
    final androidImpl = _localNotif.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.createNotificationChannel(androidChannel);

    // Init local notifications
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _localNotif.initialize(initSettings,
      onDidReceiveNotificationResponse: (details) => _handleTap(details.payload));

    // FCM token — récupéré et envoyé au backend pour notifications push
    try {
      final token = await _messaging.getToken();
      debugPrint('🔑 FCM Token: $token');
      if (token != null) {
        // Enregistrement côté serveur (non bloquant, échec silencieux)
        await _registerTokenOnServer(token).catchError((_) {});
      }
      // Écoute du rafraîchissement du token (rotation auto par FCM)
      _messaging.onTokenRefresh.listen((newToken) {
        _registerTokenOnServer(newToken).catchError((_) {});
      });
    } catch (e) {
      debugPrint('⚠️ Impossible de récupérer le token FCM: $e');
    }

    // Messages foreground
    FirebaseMessaging.onMessage.listen((message) {
      final notif = message.notification;
      if (notif == null) return;
      _localNotif.show(
        notif.hashCode,
        notif.title,
        notif.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId, _channelName,
            channelDescription: _channelDesc,
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            color: const Color(0xFF6B21A8),
          ),
          iOS: const DarwinNotificationDetails(presentAlert: true, presentBadge: true, presentSound: true),
        ),
        payload: message.data['route'] as String?,
      );
    });

    // Tap sur notification quand app en background
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _handleTap(message.data['route'] as String?);
    });

    // Notification qui a ouvert l'app depuis terminated
    final initial = await _messaging.getInitialMessage();
    if (initial != null) _handleTap(initial.data['route'] as String?);
  }

  static Future<String?> getToken() => _messaging.getToken();

  /// Envoie le token FCM au backend ZOVA pour notifications push personnalisées.
  static Future<void> _registerTokenOnServer(String token) async {
    final api = ZovaApi(); // instance stateless légère
    await api.registerFcmToken(token);
  }

  /// Appelé après login pour (re)synchroniser le token FCM.
  static Future<void> syncTokenAfterLogin(ZovaApi api) async {
    try {
      final token = await _messaging.getToken();
      if (token != null) await api.registerFcmToken(token);
    } catch (_) {/* silencieux */}
  }

  static void _handleTap(String? route) {
    if (route == null || route.isEmpty) return;
    debugPrint('🔗 Navigate to: $route');
    // Le router go_router gère la navigation depuis main.dart
  }
}
