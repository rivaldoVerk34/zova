import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Point d'accès unique au stockage sécurisé de l'application.
/// Évite de déclarer `FlutterSecureStorage()` séparément dans chaque fichier
/// — une seule instance partagée, un seul endroit à faire évoluer si besoin.
class SecureStorageService {
  static const FlutterSecureStorage instance = FlutterSecureStorage();
}
