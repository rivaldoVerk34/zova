import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final localeProvider = StateProvider<Locale>((ref) => const Locale('fr'));

class AppTranslations {
  static const Map<String, Map<String, String>> _localizedValues = {
    'fr': {
      'app_title': 'ZOVA — Social Commerce',
      'search_hint': 'Rechercher un produit, marque ou vidéo...',
      'buy_now': 'Acheter maintenant',
      'one_swipe_buy': 'GLISSER POUR ACHETER',
      'blitz_auction': '⚡ BLITZ 60s',
      'coins_earned': 'ZOVA Coins gagnés !',
      'cart': 'Panier',
      'profile': 'Profil',
      'settings': 'Paramètres',
      'language': 'Langue',
      'currency': 'Devise',
    },
    'en': {
      'app_title': 'ZOVA — Social Commerce',
      'search_hint': 'Search products, brands or videos...',
      'buy_now': 'Buy Now',
      'one_swipe_buy': 'SWIPE TO BUY',
      'blitz_auction': '⚡ BLITZ 60s',
      'coins_earned': 'ZOVA Coins earned!',
      'cart': 'Cart',
      'profile': 'Profile',
      'settings': 'Settings',
      'language': 'Language',
      'currency': 'Currency',
    },
    'es': {
      'app_title': 'ZOVA — Comercio Social',
      'search_hint': 'Buscar productos, marcas o videos...',
      'buy_now': 'Comprar Ahora',
      'one_swipe_buy': 'DESLIZAR PARA COMPRAR',
      'blitz_auction': '⚡ SUBASTA BLITZ 60s',
      'coins_earned': '¡Monedas ZOVA ganadas!',
      'cart': 'Carrito',
      'profile': 'Perfil',
      'settings': 'Ajustes',
      'language': 'Idioma',
      'currency': 'Moneda',
    },
    'ar': {
      'app_title': 'ZOVA — التجارة الاجتماعية',
      'search_hint': 'البحث عن المنتجات أو العلامات التجارية...',
      'buy_now': 'اشترِ الآن',
      'one_swipe_buy': 'مرر للشراء',
      'blitz_auction': '⚡ مزاد سريع 60 ثانية',
      'coins_earned': 'تم الحصول على عملات ZOVA!',
      'cart': 'السلة',
      'profile': 'الملف الشخصي',
      'settings': 'الإعدادات',
      'language': 'اللغة',
      'currency': 'العملة',
    },
    'fon': {
      'app_title': 'ZOVA — Social Commerce',
      'search_hint': 'Ba nu e a jlo na xɔ̀ e...',
      'buy_now': 'Xɔ̀ din víví',
      'one_swipe_buy': 'SISƐ E NA XƆ̀',
      'blitz_auction': '⚡ BLITZ 60s',
      'coins_earned': 'ZOVA Coins mɔ !',
      'cart': 'Nu xɔ̀ mɛ',
      'profile': 'Mɛɖee',
      'settings': 'Tito lɛ',
      'language': 'Gbe',
      'currency': 'Akwɛ',
    },
  };

  static String text(BuildContext context, String key, [String defaultText = '']) {
    final locale = Localizations.localeOf(context).languageCode;
    return _localizedValues[locale]?[key] ?? _localizedValues['fr']?[key] ?? defaultText;
  }
}
