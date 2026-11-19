import 'package:flutter/foundation.dart';
import 'package:zova_app/core/services/secure_storage_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/zova_api.dart';

final _storage = SecureStorageService.instance;

class AuthUser {
  final String id;
  final String username;
  final String email;
  final String role;
  final bool isVerified;
  final bool isCreator;

  const AuthUser({
    required this.id,
    required this.username,
    required this.email,
    required this.role,
    required this.isVerified,
    required this.isCreator,
  });

  factory AuthUser.fromJson(Map<String, dynamic> j) => AuthUser(
    id: j['id']?.toString() ?? '',
    username: j['username']?.toString() ?? j['email']?.toString().split('@').first ?? '',
    email: j['email']?.toString() ?? '',
    role: j['role']?.toString() ?? 'user',
    isVerified: j['is_verified'] == true || j['isVerified'] == true,
    isCreator: j['is_creator'] == true || j['isCreator'] == true,
  );
}

final authStateProvider = StateNotifierProvider<AuthNotifier, AuthUser?>((ref) {
  return AuthNotifier(ref.read(zovaApiProvider));
});

class AuthNotifier extends StateNotifier<AuthUser?> {
  final ZovaApi _api;

  AuthNotifier(this._api) : super(null) {
    _init();
  }

  Future<void> _init() async {
    try {
      final token = await _storage.read(key: 'access_token');
      if (token == null) {
        state = null;
        return;
      }
      final data = await _api.getMe();
      state = AuthUser.fromJson(data);
    } catch (e) {
      if (e is ZovaApiException && e.status == 401) {
        await _storage.deleteAll();
      }
      state = null;
    }
  }

  Future<void> login(String identifier, String password) async {
    debugPrint('🔥 AUTH LOGIN START: $identifier');
    
    try {
      final result = await _api.login(identifier, password);
      
      debugPrint('🔥 LOGIN RESULT: $result');
      debugPrint('🔥 RESULT TYPE: ${result.runtimeType}');

      

      final String? token = result['accessToken'] ?? result['token'];
      final String? refreshToken = result['refreshToken'];
      final Map<String, dynamic>? userData = result['user'] is Map<String, dynamic> 
          ? result['user'] as Map<String, dynamic>
          : null;

      if (token != null) {
        debugPrint('🔥 TOKEN: ${token.substring(0, token.length > 20 ? 20 : token.length)}...');
      }
      debugPrint('🔥 USER DATA: $userData');

      if (token == null) {
        throw Exception('Token manquant dans la réponse: ${result.keys}');
      }
      
      if (userData == null) {
        throw Exception('User manquant dans la réponse: ${result.keys}');
      }

      await _storage.write(key: 'access_token', value: token);
      if (refreshToken != null) {
        await _storage.write(key: 'refresh_token', value: refreshToken);
      }
      
      state = AuthUser.fromJson(userData);
      debugPrint('🔥 AUTH STATE: ${state?.username}');
      
    } catch (e, stack) {
      debugPrint('🔥 AUTH LOGIN ERROR: $e');
      debugPrint('🔥 STACK: $stack');
      rethrow;
    }
  }

  Future<void> loginWithGoogleToken(String googleIdToken) async {
    final result = await _api.loginWithGoogle(googleIdToken);

    final String? token = result['accessToken'];
    final String? refreshToken = result['refreshToken'];
    final Map<String, dynamic>? userData = result['user'] is Map<String, dynamic>
        ? result['user'] as Map<String, dynamic>
        : null;

    if (token == null) throw Exception('Token manquant dans la réponse Google');
    if (userData == null) throw Exception('Utilisateur manquant dans la réponse Google');

    await _storage.write(key: 'access_token', value: token);
    if (refreshToken != null) {
      await _storage.write(key: 'refresh_token', value: refreshToken);
    }

    state = AuthUser.fromJson(userData);
  }

  Future<void> loginWithFacebookToken(String facebookAccessToken) async {
    final result = await _api.loginWithFacebook(facebookAccessToken);

    final String? token = result['accessToken'];
    final String? refreshToken = result['refreshToken'];
    final Map<String, dynamic>? userData = result['user'] is Map<String, dynamic>
        ? result['user'] as Map<String, dynamic>
        : null;

    if (token == null) throw Exception('Token manquant dans la réponse Facebook');
    if (userData == null) throw Exception('Utilisateur manquant dans la réponse Facebook');

    await _storage.write(key: 'access_token', value: token);
    if (refreshToken != null) {
      await _storage.write(key: 'refresh_token', value: refreshToken);
    }

    state = AuthUser.fromJson(userData);
  }

  Future<Map<String, dynamic>> register(String username, String email, String password) async {
    return await _api.register(username, email, password);
  }

  Future<void> logout() async {
    try {
      await _api.logout();
    } finally {
      await _storage.deleteAll();
      state = null;
    }
  }

  Future<String?> getToken() => _storage.read(key: 'access_token');

  Future<void> loadUser() async {
    try {
      final data = await _api.getMe();
      state = AuthUser.fromJson(data);
    } catch (_) {
      await _storage.deleteAll();
      state = null;
    }
  }
}