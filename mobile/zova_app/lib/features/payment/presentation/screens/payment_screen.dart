import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../../core/api/zova_api.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../models/order.dart';
import 'crypto_payment_screen.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  final Order order;
  const PaymentScreen({super.key, required this.order});

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  String  _provider = 'fedapay';
  String  _method   = 'mtn_open';
  String  _cryptoCurrency = 'usdttrc20';
  bool    _loading  = false;
  String? _error;

  final _providers = [
    {'value': 'fedapay',  'label': 'FedaPay',  'logo': '🏦'},
    {'value': 'cinetpay', 'label': 'CinetPay', 'logo': '💳'},
    {'value': 'crypto',   'label': 'Crypto',   'logo': '₿'},
  ];

  final _methods = [
    {'value': 'mtn_open', 'label': 'MTN Mobile Money', 'icon': Icons.phone_android},
    {'value': 'moov',     'label': 'Moov Money',        'icon': Icons.phone_android},
    {'value': 'card',     'label': 'Carte bancaire',    'icon': Icons.credit_card},
  ];

  // Sélection courte et lisible plutôt que les 150+ devises brutes de l'API,
  // pour une expérience utilisable. Les codes correspondent exactement à ceux
  // attendus par NOWPayments (voir GET /payments/crypto/currencies).
  final _cryptoCurrencies = [
    {'value': 'usdttrc20', 'label': 'USDT (TRC20)', 'sub': 'Frais très bas'},
    {'value': 'usdterc20', 'label': 'USDT (ERC20)', 'sub': 'Réseau Ethereum'},
    {'value': 'btc',       'label': 'Bitcoin',       'sub': 'BTC'},
    {'value': 'eth',       'label': 'Ethereum',      'sub': 'ETH'},
    {'value': 'usdc',      'label': 'USD Coin',      'sub': 'USDC'},
    {'value': 'ton',       'label': 'Toncoin',       'sub': 'TON'},
  ];

  Future<void> _initiatePayment() async {
    setState(() { _loading = true; _error = null; });
    try {
      final api  = ref.read(zovaApiProvider);
      final data = await api.initiatePayment(
        orderId: widget.order.id,
        provider: _provider,
        method: _provider == 'crypto' ? null : _method,
        payCurrency: _provider == 'crypto' ? _cryptoCurrency : null,
      );

      if (!mounted) return;

      if (_provider == 'crypto') {
        final crypto = data['crypto'] as Map<String, dynamic>?;
        if (crypto == null) throw Exception('Détails de paiement crypto manquants');
        await Navigator.push(context, MaterialPageRoute(
          builder: (_) => CryptoPaymentScreen(
            orderId: widget.order.id,
            payAddress: crypto['payAddress'] as String,
            payAmount: (crypto['payAmount'] as num).toDouble(),
            payCurrency: crypto['payCurrency'] as String,
          ),
        ));
        return;
      }

      final checkoutUrl = data['checkout_url'] as String?;
      if (checkoutUrl == null) throw Exception('URL de paiement manquante');
      await Navigator.push(context, MaterialPageRoute(
        builder: (_) => _PaymentWebView(
          url    : checkoutUrl,
          orderId: widget.order.id,
          onSuccess: () => Navigator.pushNamedAndRemoveUntil(
            context, '/orders', (r) => r.isFirst,
          ),
        ),
      ));
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('Paiement', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white, foregroundColor: Colors.black, elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Récapitulatif', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const Divider(height: 20),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('#${widget.order.id.substring(0, 8).toUpperCase()}',
                    style: const TextStyle(color: Colors.grey)),
                Text(CurrencyFormatter.format(widget.order.total, currencyCode: widget.order.currencyCode),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ]),
            ]),
          ),
          const SizedBox(height: 20),
          const Text('Plateforme', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 10),
          Row(children: _providers.map((p) => Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _provider = p['value'] as String),
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _provider == p['value'] ? Colors.black : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _provider == p['value'] ? Colors.black : Colors.grey.shade300),
                ),
                child: Column(children: [
                  Text(p['logo'] as String, style: const TextStyle(fontSize: 24)),
                  const SizedBox(height: 4),
                  Text(p['label'] as String, style: TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 13,
                    color: _provider == p['value'] ? Colors.white : Colors.black,
                  )),
                ]),
              ),
            ),
          )).toList()),
          const SizedBox(height: 20),
          if (_provider == 'crypto') ...[
            const Text('Cryptomonnaie', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 10),
            ..._cryptoCurrencies.map((c) => GestureDetector(
              onTap: () => setState(() => _cryptoCurrency = c['value'] as String),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _cryptoCurrency == c['value'] ? Colors.black : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _cryptoCurrency == c['value'] ? Colors.black : Colors.grey.shade300),
                ),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c['label'] as String, style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _cryptoCurrency == c['value'] ? Colors.white : Colors.black,
                      )),
                      Text(c['sub'] as String, style: TextStyle(
                        fontSize: 12,
                        color: _cryptoCurrency == c['value'] ? Colors.white70 : Colors.grey,
                      )),
                    ]),
                  ),
                  if (_cryptoCurrency == c['value']) const Icon(Icons.check_circle, color: Colors.white, size: 20),
                ]),
              ),
            )),
          ] else ...[
            const Text('Moyen de paiement', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 10),
            ..._methods.map((m) => GestureDetector(
              onTap: () => setState(() => _method = m['value'] as String),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _method == m['value'] ? Colors.black : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _method == m['value'] ? Colors.black : Colors.grey.shade300),
                ),
                child: Row(children: [
                  Icon(m['icon'] as IconData, color: _method == m['value'] ? Colors.white : Colors.black),
                  const SizedBox(width: 12),
                  Text(m['label'] as String, style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: _method == m['value'] ? Colors.white : Colors.black,
                  )),
                  const Spacer(),
                  if (_method == m['value']) const Icon(Icons.check_circle, color: Colors.white, size: 20),
                ]),
              ),
            )),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(_error!, style: const TextStyle(color: Colors.red))),
              ]),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _loading ? null : _initiatePayment,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _loading
                  ? const SizedBox(height: 20, width: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text('Payer ${CurrencyFormatter.format(widget.order.total, currencyCode: widget.order.currencyCode)}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ),
        ]),
      ),
    );
  }
}

class _PaymentWebView extends StatefulWidget {
  final String url, orderId;
  final VoidCallback onSuccess;
  const _PaymentWebView({required this.url, required this.orderId, required this.onSuccess});

  @override
  State<_PaymentWebView> createState() => _PaymentWebViewState();
}

class _PaymentWebViewState extends State<_PaymentWebView> {
  late final WebViewController _controller;
  bool _webLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) => setState(() => _webLoading = true),
        onPageFinished: (url) {
          setState(() => _webLoading = false);
          if (url.contains(widget.orderId) && url.contains('payment=done')) widget.onSuccess();
        },
      ))
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Paiement sécurisé'),
          backgroundColor: Colors.white, foregroundColor: Colors.black, elevation: 0),
      body: Stack(children: [
        WebViewWidget(controller: _controller),
        if (_webLoading) const Center(child: CircularProgressIndicator()),
      ]),
    );
  }
}
