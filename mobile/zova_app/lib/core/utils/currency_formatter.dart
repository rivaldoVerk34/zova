import 'package:intl/intl.dart';

/// Formateur de devises international unifié pour ZOVA.
/// Supporte XOF (FCFA), EUR (€), USD ($), GBP (£), CAD, NGN, etc.
class CurrencyFormatter {
  CurrencyFormatter._();

  static String format(num amount, {String currencyCode = 'USD', String? locale}) {
    final code = currencyCode.trim().isEmpty ? 'USD' : currencyCode.trim().toUpperCase();
    final isZeroDecimal = code == 'XOF' || code == 'XAF' || code == 'JPY' || code == 'KRW';
    final decimalDigits = isZeroDecimal ? 0 : (amount % 1 == 0 ? 0 : 2);

    try {
      final symbol = _symbolFor(code);
      final fmt = NumberFormat.currency(
        locale: locale ?? 'fr_FR',
        symbol: symbol,
        decimalDigits: decimalDigits,
      );
      return fmt.format(amount);
    } catch (_) {
      return '${amount.toStringAsFixed(decimalDigits)} $code';
    }
  }

  static String _symbolFor(String code) {
    switch (code) {
      case 'XOF':
      case 'XAF':
        return 'FCFA';
      case 'EUR':
        return '€';
      case 'USD':
        return '\$';
      case 'GBP':
        return '£';
      case 'NGN':
        return '₦';
      case 'GHS':
        return '₵';
      case 'MAD':
        return 'MAD';
      default:
        return code;
    }
  }
}

