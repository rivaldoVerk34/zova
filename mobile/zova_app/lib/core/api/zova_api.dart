import 'package:dio/dio.dart';
import 'dart:convert';
import 'dart:math';
import 'package:http_parser/http_parser.dart';
import 'package:zova_app/core/services/secure_storage_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final _storage = SecureStorageService.instance;

const String _kCustomApiUrl = String.fromEnvironment('API_URL');

String get _baseUrl {
  if (_kCustomApiUrl.isNotEmpty) return _kCustomApiUrl;
  if (kIsWeb) return 'http://localhost:3001/api/v1';
  if (defaultTargetPlatform == TargetPlatform.android) {
    // Émulateur Android (10.0.2.2). Pour appareil physique, passer --dart-define=API_URL=http://<IP>:3001/api/v1
    return 'http://10.0.2.2:3001/api/v1';
  }
  return 'http://localhost:3001/api/v1';
}

/// URL racine Socket.IO dérivée de l'URL API (sans le suffixe `/api/v1`).
String get zovaSocketBaseUrl {
  final base = _baseUrl;
  return base.endsWith('/api/v1') ? base.substring(0, base.length - 7) : base;
}

final zovaApiProvider = Provider<ZovaApi>((ref) => ZovaApi());

/// Clés des paiements pas encore aboutis, réutilisées en cas de nouvel essai.
final _pendingKeys = <String, String>{};

class ZovaApiException implements Exception {
  final String message, code;
  final int status;
  ZovaApiException({required this.message, required this.code, required this.status});
  @override String toString() => message;
}

class ZovaApi {
  late final Dio _dio;

  /// Accès public au client Dio configuré (base URL, headers auth, intercepteurs)
  /// pour les appels ponctuels qui ne passent pas par une méthode dédiée de cette classe.
  Dio get dioClient => _dio;

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) => _dio.get<T>(path, queryParameters: queryParameters, options: options);

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) => _dio.post<T>(path, data: data, queryParameters: queryParameters, options: options);

  ZovaApi() {
    _dio = Dio(BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': 'true',
        // Indique au backend s'il peut renvoyer le refresh token en JSON (mobile, pas de cookie natif)
        // ou s'il doit s'appuyer uniquement sur le cookie httpOnly (web, protection anti-XSS)
        'X-Client-Platform': kIsWeb ? 'web' : 'mobile',
      },
      extra: kIsWeb ? {'withCredentials': true} : const {},
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: 'access_token');
        if (token != null) options.headers['Authorization'] = 'Bearer $token';

        // Protection anti-double-débit : Idempotency-Key automatique sur tout POST financier
        if (options.method.toUpperCase() == 'POST' &&
            !options.headers.containsKey('Idempotency-Key')) {
          final p = options.path;
          if (p.contains('/payments/') ||
              p.contains('/group-deals') ||
              p.contains('/seller/subscribe-gold') ||
              p.contains('/super-chat') ||
              p.contains('/promote') ||
              p.contains('/tontines') ||
              p.contains('/auctions')) {
            final rand = Random.secure();
            final fingerprint = '${options.path}|${options.data}';
            final key = _pendingKeys.putIfAbsent(fingerprint, () =>
                '${DateTime.now().microsecondsSinceEpoch}-${rand.nextInt(1 << 31)}-${rand.nextInt(1 << 31)}');
            options.headers['Idempotency-Key'] = key;
            options.extra['idemFingerprint'] = fingerprint;
          }
        }
        handler.next(options);
      },
      onResponse: (response, handler) {
        _pendingKeys.remove(response.requestOptions.extra['idemFingerprint']);
        handler.next(response);
      },
      onError: (error, handler) async {
        final code = error.response?.statusCode;
        if (code != null && code < 500 && code != 409 && code != 401) {
          _pendingKeys.remove(error.requestOptions.extra['idemFingerprint']);
        }
        if (error.response?.statusCode == 401 && !error.requestOptions.path.contains('/auth/refresh')) {
          try {
            final refresh = await _storage.read(key: 'refresh_token');
            final hasRefresh = refresh != null && refresh.isNotEmpty;
            if (hasRefresh || kIsWeb) {
              // Sur web, le refresh token est stocké dans le cookie httpOnly zova_refresh (withCredentials: true)
              final tempDio = Dio(BaseOptions(
                baseUrl: _baseUrl,
                headers: {'X-Client-Platform': kIsWeb ? 'web' : 'mobile'},
                extra: kIsWeb ? {'withCredentials': true} : const {},
              ));
              final res = await tempDio.post(
                '/auth/refresh',
                data: hasRefresh ? {'refreshToken': refresh} : const {},
              );
              if (res.data['success'] == true) {
                final newToken = res.data['data']['accessToken'] as String;
                await _storage.write(key: 'access_token', value: newToken);
                final newRefresh = res.data['data']['refreshToken'] as String?;
                if (newRefresh != null && newRefresh.isNotEmpty) {
                  await _storage.write(key: 'refresh_token', value: newRefresh);
                }
                error.requestOptions.headers['Authorization'] = 'Bearer $newToken';
                final retryRes = await _dio.fetch(error.requestOptions);
                return handler.resolve(retryRes);
              } else {
                await _storage.deleteAll();
              }
            } else {
              await _storage.deleteAll();
            }
          } catch (_) {
            await _storage.deleteAll();
          }
        }
        handler.next(error);
      },
    ));
  }

  Future<Map<String, dynamic>> login(String identifier, String password) async {
    try {
      final res = await _dio.post('/auth/login', data: {
        'identifier': identifier,
        'password': password,
      });
      final responseData = res.data;
      if (kDebugMode) print('🔥 LOGIN RESPONSE: $responseData');
      if (responseData == null) throw ZovaApiException(message: 'Réponse vide du serveur', code: 'EMPTY_RESPONSE', status: 0);
      if (responseData['success'] == true) {
        final data = responseData['data'];
        if (data == null) throw ZovaApiException(message: 'Données manquantes', code: 'MISSING_DATA', status: res.statusCode ?? 400);
        return {
          'user': data['user'] ?? {},
          'accessToken': data['accessToken'] ?? '',
          'refreshToken': data['refreshToken'] ?? '',
          'expiresIn': data['expiresIn'] ?? 900,
        };
      }
      throw ZovaApiException(
        message: responseData['error']?['message'] ?? responseData['message'] ?? 'Erreur de connexion',
        code: responseData['error']?['code'] ?? 'LOGIN_FAILED',
        status: res.statusCode ?? 400,
      );
    } on DioException catch (e) {
      if (kDebugMode) print('🔥 DioException on login: ${e.message}');
      final d = e.response?.data;
      final httpStatus = e.response?.statusCode ?? 401;

      // 429 Rate Limit : message propre sans crash de cast
      if (httpStatus == 429) {
        throw ZovaApiException(
          message: 'Trop de tentatives. Réessayez dans quelques minutes.',
          code: 'RATE_LIMITED',
          status: 429,
        );
      }

      if (d != null && d is Map) {
        final errorBlock = d['error'];
        final msg = (errorBlock is Map ? errorBlock['message'] : null)
            ?? d['message']
            ?? 'Identifiants incorrects';
        final code = (errorBlock is Map ? errorBlock['code'] : null)
            ?? 'INVALID_CREDENTIALS';
        throw ZovaApiException(
          message: msg is String ? msg : 'Identifiants incorrects',
          code: code is String ? code : 'INVALID_CREDENTIALS',
          status: httpStatus,
        );
      }
      throw ZovaApiException(
        message: 'Connexion au serveur impossible. Vérifiez votre connexion internet.',
        code: 'NETWORK_ERROR',
        status: httpStatus,
      );
    }
  }

  Future<Map<String, dynamic>> register(String username, String email, String password) async {
    try {
      final res = await _dio.post('/auth/register', data: {'username': username, 'email': email, 'password': password});
      final responseData = res.data;
      if (responseData['success'] == true) {
        final data = responseData['data'];
        return {'user': data['user'] ?? {}, 'accessToken': data['accessToken'] ?? '', 'refreshToken': data['refreshToken'] ?? ''};
      }
      throw ZovaApiException(message: responseData['error']?['message'] ?? 'Erreur d\'inscription', code: responseData['error']?['code'] ?? 'REGISTER_FAILED', status: res.statusCode ?? 400);
    } on DioException catch (e) {
      final d = e.response?.data;
      if (d != null) {
        String message = 'Erreur d\'inscription';
        if (d['errors'] is List && d['errors'].isNotEmpty) message = d['errors'][0]['msg'] ?? message;
        else if (d['error']?['message'] != null) message = d['error']['message'];
        throw ZovaApiException(message: message, code: d?['error']?['code'] ?? 'REGISTER_FAILED', status: e.response?.statusCode ?? 400);
      }
      // Aucune réponse structurée du serveur (timeout, hors-ligne, panne) : on ne simule jamais un succès
      throw ZovaApiException(
        message: 'Connexion au serveur impossible. Vérifiez votre connexion internet.',
        code: 'NETWORK_ERROR',
        status: e.response?.statusCode ?? 0,
      );
    }
  }

  Future<Map<String, dynamic>> getMe() async {
    final res = await _dio.get('/auth/me');
    final data = res.data;
    return data['data'] ?? data ?? {};
  }

  Future<Map<String, dynamic>> sendAssistantMessage(String message) async {
    final res = await _dio.post('/assistant/message', data: {'message': message});
    final data = res.data;
    return Map<String, dynamic>.from(data['data'] ?? {});
  }

  /// Version streaming : émet un événement par morceau de texte reçu ({'delta': '...'})
  /// puis un dernier événement {'done': true, ...} avec les métadonnées de fin.
  Stream<Map<String, dynamic>> sendAssistantMessageStream(String message) async* {
    final response = await _dio.post(
      '/assistant/message/stream',
      data: {'message': message},
      options: Options(responseType: ResponseType.stream),
    );

    final byteStream = response.data.stream as Stream<List<int>>;
    final lineStream = byteStream.transform(utf8.decoder).transform(const LineSplitter());

    await for (final line in lineStream) {
      if (line.trim().isEmpty) continue;
      try {
        yield jsonDecode(line) as Map<String, dynamic>;
      } catch (_) {
        // Ligne malformée ou incomplète (rare, coupure réseau) : on l'ignore plutôt
        // que de faire planter tout le flux pour un seul morceau corrompu.
      }
    }
  }

  Future<Map<String, dynamic>> getAssistantConversationId() async {
    try {
      final res = await _dio.get('/assistant/conversation-id');
      final data = res.data;
      final payload = data['data'];
      if (payload is Map<String, dynamic> && (payload['conversationId'] ?? payload['id']) != null) {
        return payload;
      }
      throw ZovaApiException(
        message: 'Conversation IA introuvable',
        code: 'ASSISTANT_UNAVAILABLE',
        status: 500,
      );
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(
        message: d?['error']?['message'] ?? 'Impossible de joindre le Copilote IA',
        code: d?['error']?['code'] ?? 'NETWORK_ERROR',
        status: e.response?.statusCode ?? 0,
      );
    }
  }

  Future<void> sendOtp(String identifier, String purpose) async {
    await _dio.post('/auth/otp/send', data: {'identifier': identifier, 'purpose': purpose});
  }

  Future<void> resetPassword({required String identifier, required String otp, required String newPassword}) async {
    try {
      await _dio.post('/auth/password/reset', data: {'identifier': identifier, 'otp': otp, 'newPassword': newPassword});
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(message: d?['error']?['message'] ?? 'Erreur réinitialisation', code: 'RESET_FAILED', status: e.response?.statusCode ?? 0);
    }
  }
  Future<Map<String, dynamic>> verifyOtp(String identifier, String code, String purpose) async {
    final res = await _dio.post('/auth/otp/verify', data: {'identifier': identifier, 'code': code, 'purpose': purpose});
    final data = res.data;
    return data['data'] ?? data ?? {};
  }

  Future<List<String>> getSmartReplies(String lastMessage) async {
    try {
      final res = await _dio.post('/assistant/smart-replies', data: {'lastMessage': lastMessage});
      final suggestions = res.data['data']?['suggestions'] as List?;
      return suggestions?.map((e) => e.toString()).toList() ?? [];
    } catch (_) {
      return [];
    }
  }

  Future<void> logout() async {
    await _dio.post('/auth/logout');
    await _storage.deleteAll();
  }

  Future<List<dynamic>> getFeed({int page = 1}) async {
    try {
      final res = await _dio.get('/videos/feed', queryParameters: {'page': page, 'limit': 10});
      final data = res.data;
      if (data == null) return [];
      if (data['success'] == true && data['data'] != null) {
        final videos = data['data'] is List ? data['data'] : data['data']['videos'];
        return videos ?? [];
      }
      return [];
    } on DioException catch (_) { return []; }
    catch (_) { return []; }
  }

  Future<List<dynamic>> getTrending({int page = 1}) async {
    try {
      final res = await _dio.get('/videos/trending', queryParameters: {'page': page, 'limit': 20});
      final data = res.data;
      if (data == null) return [];
      if (data['success'] == true && data['data'] != null) {
        final videos = data['data'] is List ? data['data'] : data['data']['videos'];
        return videos ?? [];
      }
      return [];
    } on DioException catch (_) { return []; }
    catch (_) { return []; }
  }

  Future<Map<String, dynamic>> getImpactMetrics() async {
    try {
      final res = await _dio.get('/impact');
      final data = res.data;
      if (data == null) return {};
      if (data['success'] == true && data['data'] != null) {
        return data['data'] as Map<String, dynamic>;
      }
      return {};
    } on DioException catch (_) { return {}; }
    catch (_) { return {}; }
  }
  Future<void> likeVideo(String videoId) async { await _dio.post('/social/like/$videoId'); }
  Future<void> unlikeVideo(String videoId) async { await _dio.delete('/social/like/$videoId'); }

  Future<List<Map<String, dynamic>>> getComments(String videoId) async {
    try {
      final res = await _dio.get('/videos/$videoId/comments');
      final data = res.data;
      if (data is List) return data.cast<Map<String, dynamic>>();
      else if (data != null && data['data'] is List) return (data['data'] as List).cast<Map<String, dynamic>>();
      else if (data != null && data['comments'] is List) return (data['comments'] as List).cast<Map<String, dynamic>>();
      return [];
    } on DioException catch (_) { return []; }
    catch (_) { return []; }
  }

  Future<Map<String, dynamic>> postComment(String videoId, String content) async {
    try {
      final res = await _dio.post('/videos/$videoId/comments', data: {'content': content});
      final data = res.data;
      if (data != null && data['data'] != null) return data['data'] as Map<String, dynamic>;
      else if (data != null && data['comment'] != null) return data['comment'] as Map<String, dynamic>;
      return {};
    } catch (_) { rethrow; }
  }

  Future<Map<String, dynamic>> getMyProfile() async {
    final res = await _dio.get('/users/me/profile');
    final data = res.data;
    return data['data'] ?? data ?? {};
  }

  Future<void> deleteComment(String videoId, String commentId) async {
    await _dio.delete('/videos/$videoId/comments/$commentId');
  }

  Future<void> likeComment(String videoId, String commentId) async {
    await _dio.post('/videos/$videoId/comments/$commentId/like');
  }

  Future<void> unlikeComment(String videoId, String commentId) async {
    await _dio.delete('/videos/$videoId/comments/$commentId/like');
  }

  Future<void> follow(String userId) async { await _dio.post('/social/follow/$userId'); }
  Future<void> unfollow(String userId) async { await _dio.delete('/social/follow/$userId'); }

  Future<Map<String, dynamic>> getUserProfile(String userId) async {
    final res = await _dio.get('/users/$userId/profile');
    final data = res.data;
    return data['data']?['profile'] ?? data['profile'] ?? {};
  }

  Future<Map<String, dynamic>> getUserStats(String userId) async {
    final res = await _dio.get('/users/me/stats');
    final data = res.data;
    return data['data']?['stats'] ?? data['stats'] ?? {};
  }

  Future<void> updateProfile(Map<String, dynamic> data) async {
    await _dio.patch('/users/me', data: data);
  }

  Future<List<dynamic>> getNotifications({int page = 1}) async {
    final res = await _dio.get('/notifications', queryParameters: {'page': page});
    final data = res.data;
    return data['data']?['notifications'] ?? data['notifications'] ?? [];
  }

  Future<void> markNotificationRead(String id) async {
    await _dio.patch('/notifications/$id/read');
  }

  Future<List<dynamic>> getProducts({String? category, int page = 1}) async {
    final res = await _dio.get('/commerce/products', queryParameters: {'category': category, 'page': page});
    final data = res.data;
    return data['data']?['products'] ?? data['products'] ?? [];
  }

  Future<Map<String, dynamic>> getProduct(String productId) async {
    final res = await _dio.get('/commerce/products/$productId');
    final data = res.data;
    return data['data']?['product'] ?? data['product'] ?? {};
  }

  Future<Map<String, dynamic>> getWallet() async {
    final res = await _dio.get('/payments/wallet');
    final data = res.data;
    return data['data']?['wallet'] ?? data['wallet'] ?? {};
  }

  Future<Map<String, dynamic>> getWalletTransactions({String? type, String? status, int page = 1, int limit = 20}) async {
    final res = await _dio.get('/payments/wallet/transactions', queryParameters: {
      if (type != null) 'type': type,
      if (status != null) 'status': status,
      'page': page,
      'limit': limit,
    });
    return res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
  }

  Future<List<dynamic>> getCoinPackages() async {
    final res = await _dio.get('/payments/coins/packages');
    final data = res.data;
    if (data['data'] is List) return data['data'] as List;
    return data['data']?['packages'] ?? data['packages'] ?? [];
  }

  Future<Map<String, dynamic>> getCoinBalance() async {
    final res = await _dio.get('/payments/coins/balance');
    final data = res.data;
    return (data['data'] is Map<String, dynamic>) ? data['data'] as Map<String, dynamic> : {};
  }

  Future<Map<String, dynamic>> buyCoins({
    required String packageId,
    String provider = 'fedapay',
    String? payCurrency,
  }) async {
    final res = await _dio.post('/payments/coins/buy', data: {
      'packageId': packageId,
      'provider': provider,
      if (payCurrency != null) 'payCurrency': payCurrency,
    });
    final data = res.data;
    return (data['data'] is Map<String, dynamic>) ? data['data'] as Map<String, dynamic> : data;
  }

  Future<List<dynamic>> getPaymentMethods() async {
    final res = await _dio.get('/payments/methods');
    final data = res.data;
    if (data['data'] is List) return data['data'] as List;
    return (data['data']?['methods'] ?? data['methods'] ?? []) as List<dynamic>;
  }

  Future<Map<String, dynamic>> addMobileMoneyMethod({
    required String mobileNumber,
    required String mobileProvider,
  }) async {
    final res = await _dio.post('/payments/methods/mobile-money', data: {
      'mobileNumber': mobileNumber,
      'mobileProvider': mobileProvider,
    });
    final data = res.data;
    return (data['data'] is Map<String, dynamic>) ? data['data'] as Map<String, dynamic> : data;
  }

  Future<Map<String, dynamic>> requestWithdrawal({
    required double amount,
    required String paymentMethodId,
    bool isExpress = false,
  }) async {
    final res = await _dio.post('/payments/wallet/withdraw', data: {
      'amount': amount,
      'paymentMethodId': paymentMethodId,
      'isExpress': isExpress,
    });
    return res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
  }

  // ── ZOVA PROMOTE (Sponsorisation Vidéo) ───────────────────────
  Future<List<dynamic>> getPromotionPackages() async {
    try {
      final res = await _dio.get('/videos/promote/packages');
      return (res.data['data'] is List) ? res.data['data'] as List : [];
    } on DioException catch (_) { return []; }
  }

  Future<Map<String, dynamic>> launchPromotion({
    required String videoId,
    String? packageId,
    double? customBudget,
  }) async {
    final res = await _dio.post('/videos/promote/launch', data: {
      'videoId': videoId,
      if (packageId != null) 'packageId': packageId,
      if (customBudget != null) 'customBudget': customBudget,
    });
    return (res.data['data'] is Map<String, dynamic>) ? res.data['data'] as Map<String, dynamic> : {};
  }

  Future<List<dynamic>> getMyPromotions() async {
    try {
      final res = await _dio.get('/videos/promote/my-campaigns');
      return (res.data['data'] is List) ? res.data['data'] as List : [];
    } on DioException catch (_) { return []; }
  }

  // ── LIVE BATTLES PK (Duels & 50/50 Split Cadeaux) ─────────────
  Future<Map<String, dynamic>> startLiveBattle({
    required String hostStreamId,
    required String challengerStreamId,
    int durationSeconds = 300,
  }) async {
    final res = await _dio.post('/live/$hostStreamId/battle/start', data: {
      'challengerStreamId': challengerStreamId,
      'durationSeconds': durationSeconds,
    });
    return (res.data['data'] is Map<String, dynamic>) ? res.data['data'] as Map<String, dynamic> : {};
  }

  Future<Map<String, dynamic>?> getActiveBattle(String streamId) async {
    try {
      final res = await _dio.get('/live/$streamId/battle');
      return (res.data['data'] is Map<String, dynamic>) ? res.data['data'] as Map<String, dynamic> : null;
    } on DioException catch (_) { return null; }
  }

  Future<Map<String, dynamic>> publishVideo({
    required String title, required String description,
    required List<String> hashtags, required String visibility, required int durationMs,
  }) async {
    final res = await _dio.post('/videos/upload/presign', data: {'filename': 'video.mp4', 'contentType': 'video/mp4', 'fileSize': 10000000});
    final videoId = res.data['data']['dbVideoId'];
    final patch = await _dio.patch('/videos/$videoId/publish', data: {
      'title': title, 'description': description, 'visibility': visibility,
      'durationMs': durationMs, 'hashtags': hashtags, 'allowComments': true, 'allowDuet': true,
    });
    return patch.data['data'] as Map<String, dynamic>;
  }

  Future<void> markNotificationsRead() async { await _dio.patch('/social/notifications/read'); }

  Future<bool> isFollowing(String creatorId) async {
    final res = await _dio.get('/social/is-following/$creatorId');
    return res.data['data']?['isFollowing'] ?? false;
  }

  Future<List<dynamic>> getFollowers(String userId) async {
    final res = await _dio.get('/social/followers/$userId');
    return res.data['data']?['followers'] ?? [];
  }

  Future<List<dynamic>> getFollowing(String userId) async {
    final res = await _dio.get('/social/following/$userId');
    return res.data['data']?['following'] ?? [];
  }

  Future<List<dynamic>> getConversations() async {
    final res = await _dio.get('/messages');
    final data = res.data;
    return data['data']?['conversations'] ?? data['conversations'] ?? [];
  }

  Future<List<dynamic>> getMessages(String conversationId, {int page = 1}) async {
    final res = await _dio.get('/messages/$conversationId', queryParameters: {'page': page});
    final data = res.data;
    return data['data']?['messages'] ?? data['messages'] ?? [];
  }

  Future<Map<String, dynamic>> sendMessage(String recipientId, String content) async {
    final res = await _dio.post('/messages', data: {'recipientId': recipientId, 'content': content});
    final data = res.data;
    return data['data']?['message'] ?? data['message'] ?? {};
  }

  Future<Map<String, dynamic>> sendVoiceMessage({
    required String recipientId,
    required List<int> audioBytes,
    required String fileName,
    int durationMs = 0,
  }) async {
    final formData = FormData.fromMap({
      'recipientId': recipientId,
      'durationMs': durationMs,
      'audio': MultipartFile.fromBytes(audioBytes, filename: fileName),
    });
    final res = await _dio.post('/messages/voice', data: formData);
    final data = res.data;
    return data['data']?['message'] ?? data['message'] ?? {};
  }

  Future<Map<String, dynamic>> addMobileMoney(String number, String provider, String country) async {
    final res = await _dio.post('/payments/methods/mobile-money', data: {'mobileNumber': number, 'mobileProvider': provider, 'countryCode': country});
    final data = res.data;
    return data['data']?['method'] ?? data['method'] ?? {};
  }


  // ── LIVE ─────────────────────────────────────────────────────
  Future<List<dynamic>> getLives() async {
    try {
      final res = await _dio.get('/live');
      return res.data['data'] ?? [];
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(message: d?['error']?['message'] ?? 'Erreur chargement lives', code: d?['error']?['code'] ?? 'NETWORK_ERROR', status: e.response?.statusCode ?? 0);
    }
  }

  Future<Map<String, dynamic>> startLive({required String title, required String category, String? productId}) async {
    try {
      final res = await _dio.post('/live/start', data: {'title': title, 'category': category, if (productId != null) 'productId': productId});
      return res.data['data'] as Map<String, dynamic>;
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(message: d?['error']?['message'] ?? 'Erreur démarrage live', code: d?['error']?['code'] ?? 'LIVE_START_FAILED', status: e.response?.statusCode ?? 0);
    }
  }

  Future<Map<String, dynamic>> joinLive(String liveId) async {
    try { final res = await _dio.post('/live/$liveId/join'); return res.data['data'] as Map<String, dynamic>; }
    on DioException catch (_) { return {'viewers': 0}; }
  }

  Future<void> leaveLive(String liveId) async { try { await _dio.post('/live/$liveId/leave'); } catch (_) {} }

  Future<Map<String, dynamic>> getLiveViewers(String liveId) async {
    try { final res = await _dio.get('/live/$liveId/viewers'); return res.data['data'] as Map<String, dynamic>; }
    on DioException catch (_) { return {'viewers': 0}; }
  }

  Future<List<dynamic>> getLiveChat(String liveId) async {
    try { final res = await _dio.get('/live/$liveId/chat'); return res.data['data'] ?? []; }
    on DioException catch (_) { return []; }
  }

  Future<Map<String, dynamic>> sendLiveChat(String liveId, String message) async {
    try {
      final res = await _dio.post('/live/$liveId/chat', data: {'message': message});
      return res.data['data'] as Map<String, dynamic>;
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(message: d?['error']?['message'] ?? 'Erreur envoi message', code: d?['error']?['code'] ?? 'CHAT_FAILED', status: e.response?.statusCode ?? 0);
    }
  }

  Future<Map<String, dynamic>> getAgoraToken({required String channel, String role = 'publisher', int uid = 0}) async {
    try {
      final res = await _dio.get('/live/token', queryParameters: {'channel': channel, 'role': role, 'uid': uid});
      return res.data['data'] as Map<String, dynamic>;
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(message: d?['error']?['message'] ?? 'Erreur token Agora', code: 'AGORA_TOKEN_FAILED', status: e.response?.statusCode ?? 0);
    }
  }
  Future<void> endLive(String liveId) async {
    try { await _dio.post('/live/$liveId/end'); }
    on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(message: d?['error']?['message'] ?? 'Erreur fin live', code: d?['error']?['code'] ?? 'LIVE_END_FAILED', status: e.response?.statusCode ?? 0);
    }
  }

  Future<List<dynamic>> getVirtualGifts() async {
    try { final res = await _dio.get('/live/gifts/list'); return res.data['data'] ?? []; }
    on DioException catch (_) { return []; }
  }

  Future<void> sendGift({required String liveId, required String giftId, required int quantity}) async {
    try { await _dio.post('/live/$liveId/gift', data: {'giftId': giftId, 'quantity': quantity}); }
    on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(message: d?['error']?['message'] ?? 'Erreur envoi cadeau', code: d?['error']?['code'] ?? 'GIFT_FAILED', status: e.response?.statusCode ?? 0);
    }
  }

  Future<Map<String, dynamic>> loginWithFacebook(String accessToken) async {
    try {
      final res = await _dio.post('/auth/facebook', data: {'accessToken': accessToken});
      final data = res.data;
      if (data['success'] == true) {
        return {'user': data['data']['user'], 'accessToken': data['data']['accessToken'], 'refreshToken': data['data']['refreshToken']};
      }
      throw ZovaApiException(message: data['error']?['message'] ?? 'Erreur Facebook', code: 'FACEBOOK_ERROR', status: 400);
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(message: d?['error']?['message'] ?? 'Erreur connexion Facebook', code: 'FACEBOOK_ERROR', status: e.response?.statusCode ?? 0);
    }
  }
  Future<Map<String, dynamic>> loginWithGoogle(String idToken) async {
    try {
      final res = await _dio.post('/auth/google', data: {'idToken': idToken});
      final data = res.data;
      if (data['success'] == true) {
        return {'user': data['data']['user'], 'accessToken': data['data']['accessToken'], 'refreshToken': data['data']['refreshToken']};
      }
      throw ZovaApiException(message: data['error']?['message'] ?? 'Erreur Google', code: data['error']?['code'] ?? 'GOOGLE_ERROR', status: 400);
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(message: d?['error']?['message'] ?? 'Erreur connexion Google', code: d?['error']?['code'] ?? 'GOOGLE_ERROR', status: e.response?.statusCode ?? 0);
    }
  }

  // Mimetype -> extension : le nom de fichier ET le Content-Type doivent être cohérents,
  // sinon le serveur (multer fileFilter) rejette l'upload — critique sur le web où
  // l'XFile.path est une URL blob sans extension exploitable.
  static const _videoMimeToExt = {
    'video/mp4': 'mp4',
    'video/quicktime': 'mov',
    'video/x-matroska': 'mkv',
    'video/webm': 'webm',
    'video/mpeg': 'mpeg',
  };

  Future<Map<String, dynamic>> uploadVideo({
    required String filePath, String? mimeType, required String title, required String description,
    required List<String> hashtags, required String visibility,
    bool allowComments = true, bool allowDuet = true, void Function(double)? onProgress,
    String? musicTrackId,
  }) async {
    try {
      final videoFile = XFile(filePath);
      final videoBytes = await videoFile.readAsBytes();

      // On ne fait jamais confiance à filePath pour déduire le format (URL blob sur le web) :
      // on part du vrai mimeType si connu, avec repli raisonnable sur MP4 sinon.
      final resolvedMime = mimeType ?? 'video/mp4';
      final ext = _videoMimeToExt[resolvedMime] ?? 'mp4';

      final formData = FormData.fromMap({
        'video': MultipartFile.fromBytes(
          videoBytes,
          filename: 'upload.$ext',
          contentType: MediaType.parse(resolvedMime),
        ),
      });
      final uploadRes = await _dio.post('/videos/upload', data: formData,
        onSendProgress: (sent, total) { if (total > 0 && onProgress != null) onProgress(sent / total * 0.8); },
        options: Options(headers: {'Content-Type': 'multipart/form-data'}, sendTimeout: const Duration(minutes: 10), receiveTimeout: const Duration(minutes: 5)),
      );
      if (uploadRes.data['success'] != true) throw ZovaApiException(message: uploadRes.data['error']?['message'] ?? 'Erreur upload', code: uploadRes.data['error']?['code'] ?? 'UPLOAD_FAILED', status: 400);
      final videoId = uploadRes.data['data']['videoId'] as String;
      onProgress?.call(0.9);
      final publishRes = await _dio.patch('/videos/$videoId/publish', data: {
        'title': title, 'description': description, 'visibility': visibility,
        'hashtags': hashtags, 'allowComments': allowComments, 'allowDuet': allowDuet,
        if (musicTrackId != null) 'musicTrackId': musicTrackId,
      });
      onProgress?.call(1.0);
      if (publishRes.data['success'] != true) throw ZovaApiException(message: publishRes.data['error']?['message'] ?? 'Erreur publication', code: publishRes.data['error']?['code'] ?? 'PUBLISH_FAILED', status: 400);
      return publishRes.data['data'] as Map<String, dynamic>;
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(message: d?['error']?['message'] ?? 'Erreur réseau upload', code: d?['error']?['code'] ?? 'UPLOAD_NETWORK_ERROR', status: e.response?.statusCode ?? 0);
    }
  }

  Future<Map<String, dynamic>> uploadVideoBytes({
    required List<int> bytes, required String filename, required String title,
    required String description, required List<String> hashtags, required String visibility,
    bool allowComments = true, bool allowDuet = true, void Function(double)? onProgress,
  }) async {
    try {
      final formData = FormData.fromMap({'video': MultipartFile.fromBytes(bytes, filename: filename)});
      final uploadRes = await _dio.post('/videos/upload', data: formData,
        onSendProgress: (sent, total) { if (total > 0 && onProgress != null) onProgress(sent / total * 0.8); },
        options: Options(sendTimeout: const Duration(minutes: 10), receiveTimeout: const Duration(minutes: 5)),
      );
      if (uploadRes.data['success'] != true) throw ZovaApiException(message: uploadRes.data['error']?['message'] ?? 'Erreur upload', code: 'UPLOAD_FAILED', status: 400);
      final videoId = uploadRes.data['data']['videoId'] as String;
      onProgress?.call(0.9);
      final publishRes = await _dio.patch('/videos/$videoId/publish', data: {'title': title, 'description': description, 'visibility': visibility, 'hashtags': hashtags, 'allowComments': allowComments, 'allowDuet': allowDuet});
      onProgress?.call(1.0);
      return publishRes.data['data'] as Map<String, dynamic>;
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(message: d?['error']?['message'] ?? 'Erreur réseau', code: 'UPLOAD_NETWORK_ERROR', status: e.response?.statusCode ?? 0);
    }
  }

  Future<List<dynamic>> exploreVideos({String? search, String? hashtag, int page = 1}) async {
    try {
      final res = await _dio.get('/videos/explore', queryParameters: {'page': page, 'limit': 20, if (search != null && search.isNotEmpty) 'search': search, if (hashtag != null && hashtag.isNotEmpty) 'hashtag': hashtag});
      final data = res.data;
      if (data != null && data['success'] == true && data['data'] is List) {
        return data['data'];
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<List<dynamic>> getTrendingHashtags() async {
    try {
      final res = await _dio.get('/videos/hashtags/trending');
      final data = res.data;
      if (data['success'] == true) { final tags = data['data']; return tags is List ? tags : []; }
      return [];
    } on DioException catch (_) { return []; }
  }

  Future<List<dynamic>> getMusicLibrary() async {
    try {
      final res = await _dio.get('/videos/music/library');
      final data = res.data;
      if (data['success'] == true) { final tracks = data['data']; return tracks is List ? tracks : []; }
      return [];
    } on DioException catch (_) { return []; }
  }

  Future<List<dynamic>> getUserVideos(String username) async {
    try {
      final res = await _dio.get('/videos/user/$username');
      final data = res.data;
      if (data['success'] == true) { final videos = data['data']; return videos is List ? videos : []; }
      return [];
    } on DioException catch (_) { return []; }
  }

  // ── PANIER ────────────────────────────────────────────────────
  Future<Map<String, dynamic>> getCart() async {
    final res = await _dio.get('/commerce/cart');
    return res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
  }

  Future<void> addToCart(String variantId, int quantity) async {
    await _dio.post('/commerce/cart/add', data: {'variantId': variantId, 'qty': quantity});
  }

  Future<void> updateCartItem(String itemId, int quantity) async {
    await _dio.put('/commerce/cart/update', data: {'productId': itemId, 'qty': quantity});
  }

  Future<Map<String, dynamic>> applyPromoCode(String code) async {
    try {
      final res = await _dio.post('/commerce/cart/promo', data: {'code': code});
      return res.data['data'] as Map<String, dynamic>;
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(message: d?['error']?['message'] ?? 'Code invalide', code: d?['error']?['code'] ?? 'PROMO_ERROR', status: e.response?.statusCode ?? 0);
    }
  }
  Future<void> removeFromCart(String itemId) async {
    await _dio.delete('/commerce/cart/remove/$itemId');
  }

  Future<void> clearCart() async {
    await _dio.delete('/commerce/cart');
  }

  // ── COMMANDES ─────────────────────────────────────────────────
  Future<Map<String, dynamic>> createOrder({required Map<String, dynamic> shippingAddress, String? note}) async {
    final res = await _dio.post('/commerce/orders', data: {'shipping_address': shippingAddress, if (note != null) 'note': note});
    return res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
  }

  Future<Map<String, dynamic>> getOrders({String? status}) async {
    final res = await _dio.get('/commerce/orders', queryParameters: {if (status != null) 'status': status});
    return res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
  }

  Future<Map<String, dynamic>> getOrder(String orderId) async {
    final res = await _dio.get('/commerce/orders/$orderId');
    return res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
  }

  Future<void> confirmReceipt(String orderId) async {
    await _dio.post('/commerce/orders/$orderId/confirm-receipt');
  }

  Future<void> fileDispute(String orderId, String reason) async {
    await _dio.post('/commerce/orders/$orderId/dispute', data: {'reason': reason});
  }

  Future<List<dynamic>> listDisputes() async {
    final res = await _dio.get('/admin/disputes');
    final data = res.data;
    if (data['success'] == true) { final rows = data['data']; return rows is List ? rows : []; }
    return [];
  }

  Future<void> resolveDispute(String holdId, String decision) async {
    await _dio.post('/admin/disputes/$holdId/resolve', data: {'decision': decision});
  }

  Future<void> cancelOrder(String orderId) async {
    await _dio.delete('/commerce/orders/$orderId');
  }

  // ── PAIEMENTS ─────────────────────────────────────────────────
  Future<Map<String, dynamic>> initiatePayment({
    required String orderId,
    required String provider,
    String? method,
    String? payCurrency,
  }) async {
    final res = await _dio.post('/payments/initiate', data: {
      'order_id': orderId,
      'provider': provider,
      if (method != null) 'method': method,
      if (payCurrency != null) 'payCurrency': payCurrency,
    });
    return res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
  }

  Future<Map<String, dynamic>> getPaymentStatus(String orderId) async {
    final res = await _dio.get('/payments/$orderId');
    return res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
  }

  Future<List<String>> getCryptoCurrencies() async {
    final res = await _dio.get('/payments/crypto/currencies');
    final data = res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
    final list = data['data'];
    return list is List ? list.map((e) => e.toString()).toList() : [];
  }


  // ── PRODUITS ──────────────────────────────────────────────────
  Future<Map<String, dynamic>> getProductsList({String? category, String? search, double? minPrice, double? maxPrice, int page = 1, int limit = 20, String sort = 'created_at_desc'}) async {
    final res = await _dio.get('/products', queryParameters: {if (category != null) 'category': category, if (search != null) 'search': search, if (minPrice != null) 'minPrice': minPrice, if (maxPrice != null) 'maxPrice': maxPrice, 'page': page, 'limit': limit, 'sort': sort});
    return res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
  }

  Future<Map<String, dynamic>> getProductReviews(String productId, {String sort = 'recent', bool verifiedOnly = false, int page = 1, int limit = 10}) async {
    final res = await _dio.get('/reviews/product/$productId', queryParameters: {
      'sort': sort,
      if (verifiedOnly) 'verifiedOnly': 'true',
      'page': page,
      'limit': limit,
    });
    return res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
  }

  Future<Map<String, dynamic>> createReview(String productId, {required int rating, String? title, String? body}) async {
    final res = await _dio.post('/reviews/product/$productId', data: {
      'rating': rating,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
    });
    return res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
  }

  Future<Map<String, dynamic>> replyToReview(String reviewId, String reply) async {
    final res = await _dio.post('/reviews/$reviewId/reply', data: {'reply': reply});
    return res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
  }

  Future<void> markReviewHelpful(String reviewId) async {
    await _dio.post('/reviews/$reviewId/helpful');
  }

  Future<List<dynamic>> getCategories() async {
    final res = await _dio.get('/categories');
    final data = res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
    return (data['data'] as List?) ?? [];
  }

  Future<Map<String, dynamic>> getMyProducts({String? status, int page = 1, int limit = 20}) async {
    final res = await _dio.get('/products/mine', queryParameters: {
      if (status != null) 'status': status,
      'page': page,
      'limit': limit,
    });
    return res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
  }

  Future<Map<String, dynamic>> getProductDetail(String id) async {
    final res = await _dio.get('/commerce/products/$id');
    return res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
  }

  Future<Map<String, dynamic>> createProduct({required String name, required double basePrice, String? description, String? categoryId, List<String> tags = const [], List<Map<String, dynamic>> variants = const [], String currencyCode = 'USD'}) async {
    final res = await _dio.post('/commerce/products', data: {'title': name, 'basePrice': basePrice, 'currencyCode': currencyCode, if (description != null) 'description': description, if (categoryId != null) 'categoryId': categoryId, 'tags': tags, 'variants': variants});
    return res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
  }


  Future<Map<String, dynamic>> updateProduct(String id, Map<String, dynamic> data) async {
    final res = await _dio.put('/products/$id', data: data);
    return res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
  }

  Future<void> deleteProduct(String id) async { await _dio.delete('/products/$id'); }

  Future<List<dynamic>> uploadProductImages(String productId, List<dynamic> files) async {
    final multipartFiles = await Future.wait(files.map((f) async {
      final bytes = await f.readAsBytes();
      return MultipartFile.fromBytes(bytes, filename: f.name ?? 'image.jpg');
    }));
    final formData = FormData.fromMap({'images': multipartFiles});
    final res = await _dio.post('/products/$productId/images', data: formData);
    return res.data is List ? res.data as List : [];
  }

  Future<Map<String, dynamic>> addProductVariant(String productId, Map<String, dynamic> variant) async {
    final res = await _dio.post('/products/$productId/variants', data: variant);
    return res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : {};
  }

  Future<void> registerFcmToken(String token) async {
    try {
      await _dio.post('/auth/fcm-token', data: {'token': token, 'platform': 'android'});
    } catch (_) {}
  }
  // ── Search ──────────────────────────────────────────────────
  Future<List<dynamic>> searchUsers(String query) async {
    try {
      final res = await _dio.get('/users/search', queryParameters: {'q': query});
      return res.data['data'] as List? ?? [];
    } catch (_) { return []; }
  }

  Future<List<dynamic>> searchProducts({required String query}) async {
    try {
      final res = await _dio.get('/commerce/products', queryParameters: {'search': query});
      return res.data['data'] as List? ?? [];
    } catch (_) { return []; }
  }
  Future<List<dynamic>> getFlashSales() async {
    try {
      final res = await _dio.get('/commerce/flash-sales');
      if (res.data['success'] == true) return res.data['data'] as List;
      return [];
    } catch (_) { return []; }
  }

  Future<Map<String,dynamic>> getTrustScore(String sellerId) async {
    try {
      final res = await _dio.get('/trust/$sellerId');
      if (res.data['success'] == true) return res.data['data'] as Map<String,dynamic>;
      return {};
    } catch (_) { return {}; }
  }

  Future<void> postReview(String sellerId, {required int rating, String? comment, int? deliveryRating, int? productQuality, int? communication}) async {
    try {
      await _dio.post('/trust/$sellerId/review', data: {
        'rating': rating, 'comment': comment,
        'deliveryRating': deliveryRating, 'productQuality': productQuality, 'communication': communication,
      });
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(message: d?['error']?['message'] ?? 'Erreur', code: 'REVIEW_ERROR', status: e.response?.statusCode ?? 0);
    }
  }

  Future<List<dynamic>> getAuctions() async {
    try {
      final res = await _dio.get('/auctions');
      if (res.data['success'] == true) return res.data['data'] as List;
      return [];
    } catch (_) { return []; }
  }

  Future<Map<String,dynamic>> getAuctionDetail(String id) async {
    try {
      final res = await _dio.get('/auctions/$id');
      if (res.data['success'] == true) return res.data['data'] as Map<String,dynamic>;
      return {};
    } catch (_) { return {}; }
  }

  Future<void> placeBid(String auctionId, double amount) async {
    try {
      await _dio.post('/auctions/$auctionId/bid', data: {'amount': amount});
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(message: d?['error']?['message'] ?? 'Erreur enchère', code: 'BID_ERROR', status: e.response?.statusCode ?? 0);
    }
  }

  Future<Map<String, dynamic>> createAuction({
    required String productId,
    required double startingPrice,
    double minIncrement = 1,
    int durationMinutes = 60,
  }) async {
    try {
      final res = await _dio.post('/auctions', data: {
        'productId': productId,
        'startingPrice': startingPrice,
        'minIncrement': minIncrement,
        'durationMinutes': durationMinutes,
      });
      if (res.data['success'] == true) {
        return (res.data['data'] as Map<String, dynamic>?) ?? {};
      }
      throw ZovaApiException(message: 'Erreur création enchère', code: 'AUCTION_CREATE_ERROR', status: res.statusCode ?? 0);
    } on DioException catch (e) {
      final d = e.response?.data;
      final msg = d?['error']?['message'] ?? d?['message'] ?? 'Erreur création enchère';
      throw ZovaApiException(message: msg, code: 'AUCTION_CREATE_ERROR', status: e.response?.statusCode ?? 0);
    }
  }

  Future<Map<String,dynamic>> getAmbassadorProfile() async {
    try {
      final res = await _dio.get('/ambassador/me');
      if (res.data['success'] == true) return res.data['data'] as Map<String,dynamic>;
      return {};
    } catch (_) { return {}; }
  }

  Future<List<dynamic>> getAmbassadorLeaderboard() async {
    try {
      final res = await _dio.get('/ambassador/leaderboard');
      if (res.data['success'] == true) return res.data['data'] as List;
      return [];
    } catch (_) { return []; }
  }

  Future<void> useReferralCode(String code) async {
    try {
      await _dio.post('/ambassador/use-code', data: {'code': code});
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(message: d?['error']?['message'] ?? 'Code invalide', code: 'REFERRAL_ERROR', status: e.response?.statusCode ?? 0);
    }
  }

  Future<List<dynamic>> getCharities({String? category}) async {
    try {
      final res = await _dio.get('/charities', queryParameters: category != null ? {'category': category} : {});
      if (res.data['success'] == true) return res.data['data'] as List;
      return [];
    } catch (_) { return []; }
  }

  Future<Map<String,dynamic>> getCharityDetail(String id) async {
    try {
      final res = await _dio.get('/charities/$id');
      if (res.data['success'] == true) return res.data['data'] as Map<String,dynamic>;
      return {};
    } catch (_) { return {}; }
  }

  Future<Map<String,dynamic>> donate(String charityId, {required double amount, required String paymentMethod, String? message, bool isAnonymous = false}) async {
    try {
      final res = await _dio.post('/charities/$charityId/donate', data: {
        'amount': amount, 'paymentMethod': paymentMethod,
        'message': message, 'isAnonymous': isAnonymous,
      });
      if (res.data['success'] == true) return res.data['data'] as Map<String,dynamic>;
      return {};
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(message: d?['error']?['message'] ?? 'Erreur don', code: 'DONATE_ERROR', status: e.response?.statusCode ?? 0);
    }
  }

  Future<List<dynamic>> getGroupOrders() async {
    try {
      final res = await _dio.get('/group-orders');
      if (res.data['success'] == true) return res.data['data'] as List;
      return [];
    } catch (_) { return []; }
  }

  Future<Map<String,dynamic>> getGroupOrderDetail(String id) async {
    try {
      final res = await _dio.get('/group-orders/$id');
      if (res.data['success'] == true) return res.data['data'] as Map<String,dynamic>;
      return {};
    } catch (_) { return {}; }
  }

  Future<Map<String,dynamic>> getGroupOrder(String id) async {
    final res = await _dio.get('/group-orders/$id');
    final data = res.data;
    return data['data'] ?? {};
  }

  Future<Map<String,dynamic>> createGroupOrder({required String productId, String? variantId, int targetMembers = 2, int durationHours = 48}) async {
    final res = await _dio.post('/group-orders', data: {
      'productId': productId,
      if (variantId != null) 'variantId': variantId,
      'targetMembers': targetMembers,
      'durationHours': durationHours,
    });
    final data = res.data;
    return data['data'] ?? {};
  }

  Future<Map<String,dynamic>> joinGroupOrder(String id, String paymentMethod) async {
    try {
      final res = await _dio.post('/group-orders/$id/join', data: {'paymentMethod': paymentMethod});
      if (res.data['success'] == true) return res.data['data'] as Map<String,dynamic>;
      return {};
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(message: d?['error']?['message'] ?? 'Erreur', code: 'GROUP_ERROR', status: e.response?.statusCode ?? 0);
    }
  }

  Future<void> changePasswordWithOtp({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    try {
      final verifyRes = await _dio.post('/auth/otp/verify', data: {
        'identifier': email,
        'code'      : otp,
        'purpose'   : 'reset_password',
      });
      final tempToken = verifyRes.data['data']?['token'] ?? verifyRes.data['token'] ?? '';
      await _dio.post('/auth/password/change',
        data: {'newPassword': newPassword, 'email': email},
        options: Options(headers: {
          if (tempToken.isNotEmpty) 'Authorization': 'Bearer $tempToken',
        }),
      );
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(
        message: d?['error']?['message'] ?? d?['message'] ?? 'Erreur réinitialisation',
        code: 'PASSWORD_RESET_ERROR', status: e.response?.statusCode ?? 0);
    }
  }

  /// Téléversement sécurisé de pièce d'identité pour le badge vérifié
  Future<String> uploadVerificationDocument(String filePath) async {
    try {
      final formData = FormData.fromMap({
        'document': await MultipartFile.fromFile(filePath, filename: 'document.jpg'),
      });
      final res = await _dio.post('/users/verification-document', data: formData);
      final url = res.data['data']?['document_url'] as String?;
      if (url == null || url.isEmpty) throw Exception('URL du document introuvable');
      return url;
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(
        message: d?['error']?['message'] ?? d?['message'] ?? 'Échec du téléversement du document',
        code: 'UPLOAD_DOC_FAILED',
        status: e.response?.statusCode ?? 0,
      );
    }
  }

  Future<void> submitVerificationRequest({
    required String fullName,
    required String category, // 'creator', 'business', 'public_figure', 'merchant'
    required String documentType, // 'id_card', 'passport', 'driver_license'
    required String documentUrl,
    String? bio,
  }) async {
    try {
      await _dio.post('/users/verify-request', data: {
        'fullName': fullName,
        'category': category,
        'documentType': documentType,
        'documentUrl': documentUrl,
        'bio': bio,
      });
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(
        message: d?['error']?['message'] ?? d?['message'] ?? 'Erreur lors de la demande de vérification',
        code: d?['error']?['code'] ?? 'VERIFY_REQUEST_FAILED',
        status: e.response?.statusCode ?? 0,
      );
    }
  }

  Future<Map<String, dynamic>> getVerificationStatus() async {
    try {
      final res = await _dio.get('/users/verification-status');
      return (res.data['data'] is Map<String, dynamic>) ? res.data['data'] as Map<String, dynamic> : {};
    } on DioException catch (_) {
      return {'is_verified': false, 'latest_request': null};
    }
  }

  // ── ABONNEMENTS VIP ZOVA GOLD ─────────────────────────────────
  Future<List<dynamic>> getSubscriptionTiers() async {
    try {
      final res = await _dio.get('/subscriptions/tiers');
      return (res.data['data'] is List) ? res.data['data'] as List : [];
    } on DioException catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> getMySubscription() async {
    try {
      final res = await _dio.get('/subscriptions/me');
      return (res.data['data'] is Map<String, dynamic>) ? res.data['data'] as Map<String, dynamic> : {};
    } on DioException catch (_) {
      return {'is_premium': false, 'subscription': null};
    }
  }

  Future<Map<String, dynamic>> subscribeToVip(String tier) async {
    try {
      final res = await _dio.post('/subscriptions/subscribe', data: {'tier': tier});
      return (res.data['data'] is Map<String, dynamic>) ? res.data['data'] as Map<String, dynamic> : {};
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(
        message: d?['error']?['message'] ?? d?['message'] ?? 'Erreur lors de la souscription VIP',
        code: d?['error']?['code'] ?? 'SUB_FAILED',
        status: e.response?.statusCode ?? 0,
      );
    }
  }

  Future<void> cancelSubscription() async {
    try {
      await _dio.post('/subscriptions/cancel');
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(
        message: d?['error']?['message'] ?? d?['message'] ?? 'Erreur annulation abonnement',
        code: 'CANCEL_SUB_FAILED',
        status: e.response?.statusCode ?? 0,
      );
    }
  }

  Future<Map<String, dynamic>> rewardWatch(String videoId, int watchPct) async {
    try {
      final res = await _dio.post('/videos/$videoId/watch-reward', data: {'watchPct': watchPct});
      return res.data;
    } on DioException catch (e) {
      final d = e.response?.data;
      throw ZovaApiException(
        message: d?['error']?['message'] ?? d?['message'] ?? 'Erreur Watch-to-Earn',
        code: 'WATCH_REWARD_ERROR',
        status: e.response?.statusCode ?? 0,
      );
    }
  }
}

