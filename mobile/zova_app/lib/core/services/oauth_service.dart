import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class OAuthService {
  static const webClientId =
      '301111849182-v0grk7uerk4oa8j3r6jb0f15193n5p2a.apps.googleusercontent.com';

  static final GoogleSignIn googleSignIn = kIsWeb
      ? GoogleSignIn(clientId: webClientId, scopes: ['email', 'profile'])
      : GoogleSignIn(serverClientId: webClientId, scopes: ['email', 'profile']);

  /// Android/iOS uniquement
  static Future<String?> signInWithGoogle() async {
    await googleSignIn.signOut();
    final account = await googleSignIn.signIn();
    if (account == null) return null;
    final auth = await account.authentication;
    return auth.idToken;
  }

  static Future<void> signOutGoogle() => googleSignIn.signOut();
}
