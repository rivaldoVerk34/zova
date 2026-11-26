import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});
  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  Map<String, dynamic>? _wallet;
  Map<String, dynamic>? _coinsData;
  List<dynamic> _transactions = [];
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  int _page = 1;
  bool _hasMore = true;
  String? _filterType;
  bool _hideBalance = false;

  final _typeLabels = const {
    'purchase': 'Achat',
    'sale': 'Vente',
    'coin_purchase': 'Achat de pièces',
    'withdrawal': 'Retrait',
    'refund': 'Remboursement',
    'platform_fee': 'Commission plateforme',
    'escrow_release': 'Séquestre débloqué',
  };

  final _statusColors = const {
    'completed': ZovaColors.success,
    'pending': ZovaColors.gold,
    'failed': ZovaColors.error,
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; _page = 1; });
    try {
      final api = ref.read(zovaApiProvider);
      final results = await Future.wait([
        api.getWallet(),
        api.getWalletTransactions(type: _filterType, page: 1),
        api.getCoinBalance(),
      ]);
      if (mounted) setState(() {
        _wallet = results[0] as Map<String, dynamic>?;
        final txRes = results[1] as Map<String, dynamic>;
        _transactions = (txRes['data'] as List?) ?? [];
        final total = (txRes['meta']?['total'] as num?)?.toInt() ?? 0;
        _hasMore = _transactions.length < total;
        _coinsData = results[2] as Map<String, dynamic>?;
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { _error = 'Impossible de charger ton portefeuille'; _loading = false; });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final api = ref.read(zovaApiProvider);
      final nextPage = _page + 1;
      final res = await api.getWalletTransactions(type: _filterType, page: nextPage);
      final newItems = (res['data'] as List?) ?? [];
      final total = (res['meta']?['total'] as num?)?.toInt() ?? 0;
      if (mounted) setState(() {
        _transactions.addAll(newItems);
        _page = nextPage;
        _hasMore = _transactions.length < total;
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  double _toDouble(dynamic v) => double.tryParse(v?.toString() ?? '0') ?? 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZovaColors.bg1,
      appBar: AppBar(
        backgroundColor: ZovaColors.bg1,
        elevation: 0,
        title: const Text('Portefeuille & Finances', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _loading
        ? const Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2))
        : _error != null
          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.wifi_off_rounded, color: ZovaColors.text3Dark, size: 48),
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.white, fontSize: 14)),
              const SizedBox(height: 16),
              GestureDetector(onTap: _load, child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(color: ZovaColors.bg3, borderRadius: BorderRadius.circular(10)),
                child: const Text('Réessayer', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              )),
            ]))
          : RefreshIndicator(
              color: ZovaColors.primary,
              onRefresh: _load,
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  if (n.metrics.pixels >= n.metrics.maxScrollExtent - 200) _loadMore();
                  return false;
                },
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildBalanceCard(),
                    const SizedBox(height: 16),
                    _buildCoinsCard(),
                    const SizedBox(height: 24),
                    const Text('Historique des flux financiers', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    _buildFilterChips(),
                    const SizedBox(height: 12),
                    if (_transactions.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        child: Center(child: Column(children: [
                          const Text('💳', style: TextStyle(fontSize: 40)),
                          const SizedBox(height: 8),
                          Text('Aucune transaction pour le moment', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 13)),
                        ])),
                      )
                    else
                      ..._transactions.map((t) => _TransactionTile(
                        tx: t as Map<String, dynamic>,
                        typeLabels: _typeLabels,
                        statusColors: _statusColors,
                      )),
                    if (_loadingMore) const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2)),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildBalanceCard() {
    final available = _toDouble(_wallet?['available_balance']);
    final pending = _toDouble(_wallet?['pending_balance']);
    final totalEarned = _toDouble(_wallet?['total_earned']);
    final currency = _wallet?['currency_code']?.toString().trim() ?? 'USD';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Solde Vendeur / Créateur', style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 13)),
            Row(
              children: [
                GestureDetector(
                  onTap: () => setState(() => _hideBalance = !_hideBalance),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Icon(
                      _hideBalance ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                      color: Colors.white.withOpacity(0.85),
                      size: 18,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), borderRadius: BorderRadius.circular(8)),
                  child: const Text('SÉCURISÉ', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          _hideBalance ? '•••••• $currency' : '${available.toStringAsFixed(2)} $currency',
          style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _MiniStat(label: 'En séquestre', value: _hideBalance ? '•••• $currency' : '${pending.toStringAsFixed(2)} $currency')),
          Container(width: 1, height: 32, color: Colors.white24),
          Expanded(child: _MiniStat(label: 'Total encaissé', value: _hideBalance ? '•••• $currency' : '${totalEarned.toStringAsFixed(2)} $currency')),
        ]),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: available > 0 ? () => _showWithdrawSheet(available, currency) : null,
          child: Container(
            width: double.infinity, height: 44,
            decoration: BoxDecoration(
              color: available > 0 ? Colors.white : Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(child: Text('Retirer mes gains (Mobile Money / Crypto)',
              style: TextStyle(color: available > 0 ? ZovaColors.primary : Colors.white54, fontWeight: FontWeight.w700, fontSize: 14))),
          ),
        ),
      ]),
    );
  }

  Widget _buildCoinsCard() {
    final balance = _coinsData?['balance'] ?? 0;
    final totalPurchased = _coinsData?['total_purchased'] ?? 0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2E2405), Color(0xFF141208)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFB300).withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 50, height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFFFB300).withOpacity(0.15),
              border: Border.all(color: const Color(0xFFFFB300)),
            ),
            child: const Center(child: Text('🪙', style: TextStyle(fontSize: 24))),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ZOVA Coins Disponibles', style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 2),
                Text('$balance Coins',
                  style: const TextStyle(color: Color(0xFFFFB300), fontSize: 22, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
                Text('Achetés: $totalPurchased Coins', style: const TextStyle(color: Colors.white38, fontSize: 10)),
              ],
            ),
          ),
          GestureDetector(
            onTap: _showBuyCoinsSheet,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFFFB300), Color(0xFFFF8F00)]),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(color: const Color(0xFFFFB300).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3)),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_circle_outline_rounded, color: Colors.black, size: 16),
                  SizedBox(width: 4),
                  Text('Recharger', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w800, fontSize: 12)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showWithdrawSheet(double available, String currency) {
    HapticFeedback.lightImpact();
    final amountCtrl = TextEditingController();
    String? selectedMethodId;
    List<dynamic> methods = [];
    bool loadingMethods = true;
    String? withdrawError;
    bool isSubmitting = false;
    bool isExpress = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          if (loadingMethods) {
            ref.read(zovaApiProvider).getPaymentMethods().then((res) {
              setModalState(() {
                methods = res;
                if (methods.isNotEmpty) selectedMethodId = methods.first['id'];
                loadingMethods = false;
              });
            }).catchError((_) {
              setModalState(() => loadingMethods = false);
            });
          }

          final enteredAmount = double.tryParse(amountCtrl.text) ?? 0;
          final feeRate = isExpress ? 0.035 : 0.015;
          final fee = enteredAmount * feeRate;
          final netPayout = (enteredAmount - fee).clamp(0, double.infinity);

          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Color(0xFF131320),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Demande de Retrait', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      IconButton(icon: const Icon(Icons.close, color: Colors.white54), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Solde disponible: ${available.toStringAsFixed(2)} $currency', style: const TextStyle(color: ZovaColors.success, fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    decoration: InputDecoration(
                      labelText: 'Montant à retirer ($currency)',
                      labelStyle: const TextStyle(color: Colors.white54),
                      filled: true,
                      fillColor: const Color(0xFF1B1B2C),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                    onChanged: (_) => setModalState(() {}),
                  ),
                  const SizedBox(height: 16),
                  const Text('Délai de virement :', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setModalState(() => isExpress = false),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                            decoration: BoxDecoration(
                              color: !isExpress ? ZovaColors.primary.withOpacity(0.2) : const Color(0xFF1B1B2C),
                              border: Border.all(
                                color: !isExpress ? ZovaColors.primary : Colors.white12,
                                width: !isExpress ? 1.5 : 1,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.schedule_rounded, size: 16, color: !isExpress ? ZovaColors.primary : Colors.white54),
                                    const SizedBox(width: 6),
                                    const Text('Standard', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                const Text('Délai 24h • Frais 1.5%', style: TextStyle(color: Colors.white60, fontSize: 11)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setModalState(() => isExpress = true),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                            decoration: BoxDecoration(
                              color: isExpress ? const Color(0xFFFFB800).withOpacity(0.2) : const Color(0xFF1B1B2C),
                              border: Border.all(
                                color: isExpress ? const Color(0xFFFFB800) : Colors.white12,
                                width: isExpress ? 1.5 : 1,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.bolt_rounded, size: 16, color: isExpress ? const Color(0xFFFFB800) : Colors.white54),
                                    const SizedBox(width: 6),
                                    const Text('Express ⚡', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                const Text('< 60 secondes • Frais 3.5%', style: TextStyle(color: Color(0xFFFFD56B), fontSize: 11)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Frais de traitement (${(feeRate * 100).toStringAsFixed(1)}%):', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                      Text('${fee.toStringAsFixed(2)} $currency', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Montant net reçu:', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                      Text('${netPayout.toStringAsFixed(2)} $currency', style: const TextStyle(color: ZovaColors.success, fontSize: 14, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text('Compte de destination:', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  if (loadingMethods)
                    const Center(child: CircularProgressIndicator(color: ZovaColors.primary))
                  else if (methods.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: const Color(0xFF1E1E2E), borderRadius: BorderRadius.circular(10)),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, color: ZovaColors.gold, size: 20),
                          const SizedBox(width: 8),
                          const Expanded(child: Text('Aucun compte Mobile Money lié.', style: TextStyle(color: Colors.white70, fontSize: 12))),
                          TextButton(
                            onPressed: () => _promptAddPaymentMethod(context, () {
                              setModalState(() => loadingMethods = true);
                            }),
                            child: const Text('Ajouter', style: TextStyle(color: ZovaColors.primary, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    )
                  else
                    DropdownButtonFormField<String>(
                      value: selectedMethodId,
                      dropdownColor: const Color(0xFF1B1B2C),
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFF1B1B2C),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                      items: methods.map((m) => DropdownMenuItem<String>(
                        value: m['id'] as String,
                        child: Text('${m['type']?.toString().toUpperCase()} - ${m['mobile_number'] ?? m['last_four'] ?? ''}'),
                      )).toList(),
                      onChanged: (v) => setModalState(() => selectedMethodId = v),
                    ),
                  if (withdrawError != null) ...[
                    const SizedBox(height: 12),
                    Text(withdrawError!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity, height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isExpress ? const Color(0xFFFF8A00) : ZovaColors.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: (isSubmitting || selectedMethodId == null || enteredAmount <= 0 || enteredAmount > available)
                        ? null
                        : () async {
                            setModalState(() { isSubmitting = true; withdrawError = null; });
                            try {
                              final api = ref.read(zovaApiProvider);
                              final res = await api.requestWithdrawal(
                                amount: enteredAmount,
                                paymentMethodId: selectedMethodId!,
                                isExpress: isExpress,
                              );
                              if (mounted) {
                                HapticFeedback.heavyImpact();
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(res['message'] ?? 'Demande de retrait enregistrée avec succès.'),
                                    backgroundColor: ZovaColors.success,
                                  ),
                                );
                                _load();
                              }
                            } catch (e) {
                              setModalState(() {
                                isSubmitting = false;
                                withdrawError = 'Échec du retrait. Vérifiez votre solde et votre méthode de paiement.';
                              });
                            }
                          },
                      child: isSubmitting
                        ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                        : const Text('Confirmer le Retrait', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _promptAddPaymentMethod(BuildContext context, VoidCallback onAdded) {
    final phoneCtrl = TextEditingController();
    String provider = 'mtn';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1B1B2C),
          title: const Text('Lier Mobile Money', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: provider,
                dropdownColor: const Color(0xFF1B1B2C),
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: 'Opérateur', labelStyle: TextStyle(color: Colors.white54)),
                items: const [
                  DropdownMenuItem(value: 'mtn', child: Text('MTN Mobile Money')),
                  DropdownMenuItem(value: 'moov', child: Text('Moov Money')),
                  DropdownMenuItem(value: 'orange', child: Text('Orange Money')),
                  DropdownMenuItem(value: 'wave', child: Text('Wave')),
                ],
                onChanged: (v) => setDialogState(() => provider = v ?? 'mtn'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                style: const TextStyle(color: Colors.white),
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Numéro (ex: +22961234567)',
                  labelStyle: TextStyle(color: Colors.white54),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler', style: TextStyle(color: Colors.white54))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: ZovaColors.primary),
              onPressed: () async {
                final phone = phoneCtrl.text.trim();
                if (phone.isEmpty) return;
                try {
                  await ref.read(zovaApiProvider).addMobileMoneyMethod(mobileNumber: phone, mobileProvider: provider);
                  HapticFeedback.mediumImpact();
                  Navigator.pop(ctx);
                  onAdded();
                } catch (_) {}
              },
              child: const Text('Enregistrer', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _showBuyCoinsSheet() {
    HapticFeedback.lightImpact();
    bool loadingPackages = true;
    List<dynamic> packages = [];
    String selectedProvider = 'fedapay'; // 'fedapay' ou 'crypto'
    String selectedCurrency = 'usdttrc20';
    String? selectedPackageId;
    bool isProcessing = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          if (loadingPackages) {
            ref.read(zovaApiProvider).getCoinPackages().then((pkgs) {
              setModalState(() {
                packages = pkgs;
                if (packages.isNotEmpty) selectedPackageId = packages.first['id'];
                loadingPackages = false;
              });
            }).catchError((_) {
              setModalState(() => loadingPackages = false);
            });
          }

          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
            child: Container(
              padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
              decoration: const BoxDecoration(
                color: Color(0xFF131320),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Text('🪙', style: TextStyle(fontSize: 22)),
                        SizedBox(width: 8),
                        Text('Recharger mes ZOVA Coins', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    IconButton(icon: const Icon(Icons.close, color: Colors.white54), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                const SizedBox(height: 6),
                const Text('Utilisez vos pièces pour offrir des cadeaux en Live Shopping et obtenir des réductions exclusives.', style: TextStyle(color: Colors.white54, fontSize: 12)),
                const SizedBox(height: 16),
                const Text('Mode de paiement :', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setModalState(() => selectedProvider = 'fedapay'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selectedProvider == 'fedapay' ? const Color(0xFFFFB300).withOpacity(0.15) : const Color(0xFF1B1B2C),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: selectedProvider == 'fedapay' ? const Color(0xFFFFB300) : Colors.transparent),
                          ),
                          child: const Center(
                            child: Text('📱 Mobile Money (FCFA)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setModalState(() => selectedProvider = 'crypto'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selectedProvider == 'crypto' ? const Color(0xFFFFB300).withOpacity(0.15) : const Color(0xFF1B1B2C),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: selectedProvider == 'crypto' ? const Color(0xFFFFB300) : Colors.transparent),
                          ),
                          child: const Center(
                            child: Text('⚡ Crypto (USDT)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Choisissez votre Pack :', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                if (loadingPackages)
                  const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(color: Color(0xFFFFB300))))
                else if (packages.isEmpty)
                  const Center(child: Text('Aucun pack disponible', style: TextStyle(color: Colors.white54)))
                else
                  ...packages.map((pkg) {
                    final isSelected = selectedPackageId == pkg['id'];
                    final coins = int.tryParse(pkg['coins_amount']?.toString() ?? '0') ?? 0;
                    final bonus = int.tryParse(pkg['bonus_coins']?.toString() ?? '0') ?? 0;
                    final priceUsd = double.tryParse(pkg['price_usd']?.toString() ?? '1.0') ?? 1.0;
                    final priceXof = num.tryParse(pkg['price_xof']?.toString() ?? '') ?? (priceUsd * 655).round();
                    final isPopular = pkg['is_popular'] == true;

                    return GestureDetector(
                      onTap: () => setModalState(() => selectedPackageId = pkg['id']),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFFFFB300).withOpacity(0.12) : const Color(0xFF1B1B2C),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: isSelected ? const Color(0xFFFFB300) : const Color(0xFF2B2B3C)),
                        ),
                        child: Row(
                          children: [
                            Text(isPopular ? '🔥' : '🪙', style: const TextStyle(fontSize: 22)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text('$coins Coins', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                                      if (bonus > 0) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                          decoration: BoxDecoration(color: ZovaColors.success.withOpacity(0.2), borderRadius: BorderRadius.circular(6)),
                                          child: Text('+$bonus offerts', style: const TextStyle(color: ZovaColors.success, fontSize: 10, fontWeight: FontWeight.bold)),
                                        ),
                                      ],
                                    ],
                                  ),
                                  Text(pkg['name'] ?? 'Pack ZOVA', style: const TextStyle(color: Colors.white38, fontSize: 11)),
                                ],
                              ),
                            ),
                            Text(
                              selectedProvider == 'crypto' ? '\$${priceUsd.toStringAsFixed(2)}' : '$priceXof FCFA',
                              style: const TextStyle(color: Color(0xFFFFB300), fontWeight: FontWeight.w800, fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity, height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFB300),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: (isProcessing || selectedPackageId == null)
                      ? null
                      : () async {
                          setModalState(() => isProcessing = true);
                          try {
                            final api = ref.read(zovaApiProvider);
                            final res = await api.buyCoins(
                              packageId: selectedPackageId!,
                              provider: selectedProvider,
                              payCurrency: selectedProvider == 'crypto' ? selectedCurrency : null,
                            );

                            final checkoutUrl = res['checkout_url'];
                            if (checkoutUrl != null) {
                              final uri = Uri.parse(checkoutUrl.toString());
                              if (await canLaunchUrl(uri)) {
                                await launchUrl(uri, mode: LaunchMode.externalApplication);
                              }
                            }

                            if (mounted) {
                              HapticFeedback.heavyImpact();
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(res['message'] ?? 'Session de paiement ouverte.'),
                                  backgroundColor: const Color(0xFFFFB300),
                                ),
                              );
                              _load();
                            }
                          } catch (e) {
                            setModalState(() => isProcessing = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Échec de la commande de pièces. Réessayez.'), backgroundColor: Colors.redAccent),
                            );
                          }
                        },
                    child: isProcessing
                      ? const CircularProgressIndicator(color: Colors.black, strokeWidth: 2)
                      : const Text('Procéder au Paiement Sécurisé', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w800, fontSize: 14)),
                  ),
                ),
              ],
            ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFilterChips() {
    final filters = <String?, String>{
      null: 'Tout',
      'sale': 'Ventes',
      'purchase': 'Achats',
      'coin_purchase': 'Coins',
      'withdrawal': 'Retraits',
      'escrow_release': 'Séquestres',
    };
    return SizedBox(
      height: 34,
      child: ListView(scrollDirection: Axis.horizontal, children: filters.entries.map((e) {
        final selected = _filterType == e.key;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: GestureDetector(
            onTap: () { setState(() => _filterType = e.key); _load(); },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: selected ? ZovaColors.primary.withOpacity(0.15) : const Color(0xFF131320),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: selected ? ZovaColors.primary : const Color(0xFF1e1e2e)),
              ),
              child: Text(e.value, style: TextStyle(color: selected ? ZovaColors.primary : ZovaColors.text2Dark, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ),
        );
      }).toList()),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label, value;
  const _MiniStat({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 11)),
    const SizedBox(height: 2),
    Text(value, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
  ]);
}

class _TransactionTile extends StatelessWidget {
  final Map<String, dynamic> tx;
  final Map<String, String> typeLabels;
  final Map<String, Color> statusColors;
  const _TransactionTile({required this.tx, required this.typeLabels, required this.statusColors});

  IconData get _icon {
    switch (tx['type']?.toString()) {
      case 'sale': return Icons.trending_up_rounded;
      case 'purchase': return Icons.shopping_bag_outlined;
      case 'withdrawal': return Icons.arrow_upward_rounded;
      case 'refund': return Icons.replay_rounded;
      case 'coin_purchase': return Icons.monetization_on_outlined;
      case 'escrow_release': return Icons.verified_user_rounded;
      default: return Icons.swap_horiz_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = tx['type']?.toString() ?? '';
    final status = tx['status']?.toString() ?? '';
    final amount = double.tryParse(tx['amount']?.toString() ?? '0') ?? 0;
    final currency = tx['currency_code']?.toString().trim() ?? '';
    final isCredit = type == 'sale' || type == 'refund' || type == 'escrow_release';
    final color = statusColors[status] ?? ZovaColors.text3Dark;
    final createdAt = DateTime.tryParse(tx['created_at']?.toString() ?? '');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
      child: Row(children: [
        Container(width: 40, height: 40, decoration: BoxDecoration(color: ZovaColors.primary.withOpacity(0.12), shape: BoxShape.circle),
          child: Icon(_icon, color: ZovaColors.primary, size: 19)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(typeLabels[type] ?? type, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          if (createdAt != null)
            Text('${createdAt.day}/${createdAt.month}/${createdAt.year}', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${isCredit ? '+' : '-'}${amount.toStringAsFixed(2)} $currency',
            style: TextStyle(color: isCredit ? ZovaColors.success : Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(4)),
            child: Text(status, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w600)),
          ),
        ]),
      ]),
    );
  }
}
