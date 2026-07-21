import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});
  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  Map<String, dynamic>? _wallet;
  List<dynamic> _transactions = [];
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  int _page = 1;
  bool _hasMore = true;
  String? _filterType;

  final _typeLabels = const {
    'purchase': 'Achat',
    'sale': 'Vente',
    'coin_purchase': 'Achat de pièces',
    'withdrawal': 'Retrait',
    'refund': 'Remboursement',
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
      ]);
      if (mounted) setState(() {
        _wallet = results[0] as Map<String, dynamic>?;
        final txRes = results[1] as Map<String, dynamic>;
        _transactions = (txRes['data'] as List?) ?? [];
        final total = (txRes['meta']?['total'] as num?)?.toInt() ?? 0;
        _hasMore = _transactions.length < total;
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
        title: const Text('Portefeuille', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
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
                    const SizedBox(height: 24),
                    const Text('Historique', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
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
        Text('Solde disponible', style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 13)),
        const SizedBox(height: 6),
        Text('${available.toStringAsFixed(2)} $currency',
          style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _MiniStat(label: 'En attente', value: '${pending.toStringAsFixed(2)} $currency')),
          Container(width: 1, height: 32, color: Colors.white24),
          Expanded(child: _MiniStat(label: 'Total gagné', value: '${totalEarned.toStringAsFixed(2)} $currency')),
        ]),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: available > 0 ? () {} : null,
          child: Container(
            width: double.infinity, height: 44,
            decoration: BoxDecoration(
              color: available > 0 ? Colors.white : Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(child: Text('Retirer des fonds',
              style: TextStyle(color: available > 0 ? ZovaColors.primary : Colors.white54, fontWeight: FontWeight.w700, fontSize: 14))),
          ),
        ),
      ]),
    );
  }

  Widget _buildFilterChips() {
    final filters = <String?, String>{null: 'Tout', 'sale': 'Ventes', 'purchase': 'Achats', 'withdrawal': 'Retraits'};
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
      default: return Icons.swap_horiz_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = tx['type']?.toString() ?? '';
    final status = tx['status']?.toString() ?? '';
    final amount = double.tryParse(tx['amount']?.toString() ?? '0') ?? 0;
    final currency = tx['currency_code']?.toString().trim() ?? '';
    final isCredit = type == 'sale' || type == 'refund';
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
