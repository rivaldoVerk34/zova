import 'package:flutter/foundation.dart';

/// URL publique d'un produit, utilisée pour les QR codes et le partage.
/// ⚠️ À mettre à jour avec le vrai domaine de production une fois disponible.
class ProductUrl {
  static const String _prodDomain = 'https://zova.app';
  static const String _devWebUrl = 'http://localhost:5000';

  static String build(String productId) {
    final base = kReleaseMode ? _prodDomain : _devWebUrl;
    return '$base/#/product/$productId';
  }
}
