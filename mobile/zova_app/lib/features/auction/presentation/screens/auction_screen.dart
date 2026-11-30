import 'dart:async';
import '../../../../core/widgets/empty_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';
import '../../../../core/services/secure_storage_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/i18n/app_localizations.dart';

const _auctionGradient = LinearGradient(colors: [Color(0xFF1a0010), Color(0xFF0a0020), Color(0xFF06060E)], begin: Alignment.topLeft, end: Alignment.bottomRight);
const _accentColor = Color(0xFFFF6B00);
const _accentColor2 = Color(0xFFFF0050);

final _auctionsProvider = FutureProvider.autoDispose<List<dynamic>>((ref) async {
  try {
    final res = await ref.read(zovaApiProvider).getAuctions();
    return res;
  } catch (_) { return []; }
});

class AuctionsListScreen extends ConsumerWidget {
  const AuctionsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_auctionsProvider);
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: SafeArea(child: Column(children: [
        // Header
        Padding(padding: const EdgeInsets.fromLTRB(16,12,16,16), child: Row(children: [
          GestureDetector(onTap: () => Navigator.pop(context),
            child: Container(width:40,height:40,
              decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1e1e2e))),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18))),
          const SizedBox(width: 14),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ShaderMask(shaderCallback: (b) => const LinearGradient(colors: [_accentColor, _accentColor2]).createShader(b),
              child: const Text('Live Auctions 🔨', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, fontFamily: 'Syne'))),
            Text('Enchères en temps réel', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
          ]),
        ])),

        Expanded(child: async.when(
          loading: () => const Center(child: CircularProgressIndicator(color: _accentColor, strokeWidth: 2)),
          error: (_, __) => const Center(child: Text('Erreur', style: TextStyle(color: Colors.white))),
          data: (auctions) => RefreshIndicator(
            color: _accentColor,
            backgroundColor: const Color(0xFF131320),
            onRefresh: () => ref.refresh(_auctionsProvider.future),
            child: auctions.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 120),
                    EmptyState(
                      icon: Icons.gavel_rounded,
                      title: 'Aucune enchère active',
                      subtitle: 'Les enchères live apparaîtront ici',
                      accentColor: _accentColor,
                    ),
                  ],
                )
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                  itemCount: auctions.length,
                  itemBuilder: (_, i) => _AuctionCard(
                    auction: auctions[i] as Map<String,dynamic>,
                    onTap: () => context.push('/auction/${auctions[i]['id']}'),
                  ),
                ),
          ),
        )),
      ])),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _accentColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Créer', style: TextStyle(fontWeight: FontWeight.w700)),
        onPressed: () => _showCreateAuctionSheet(context, ref),
      ),
    );
  }

  void _showCreateAuctionSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0E0E18),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _CreateAuctionSheet(
        onCreated: () => ref.invalidate(_auctionsProvider),
      ),
    );
  }
}

class _CreateAuctionSheet extends ConsumerStatefulWidget {
  final VoidCallback onCreated;
  const _CreateAuctionSheet({required this.onCreated});
  @override
  ConsumerState<_CreateAuctionSheet> createState() => _CreateAuctionSheetState();
}

class _CreateAuctionSheetState extends ConsumerState<_CreateAuctionSheet> {
  final _priceCtrl = TextEditingController();
  final _incCtrl = TextEditingController(text: '5');
  int _durationMinutes = 60;
  List<dynamic> _products = [];
  String? _selectedProductId;
  bool _loadingProducts = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _priceCtrl.dispose();
    _incCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    try {
      final res = await ref.read(zovaApiProvider).getMyProducts(limit: 50);
      final items = (res['products'] as List?) ?? (res['items'] as List?) ?? [];
      if (mounted) {
        setState(() {
          _products = items;
          if (items.isNotEmpty) {
            _selectedProductId = items.first['id']?.toString();
          }
          _loadingProducts = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingProducts = false);
    }
  }

  Future<void> _submit() async {
    if (_selectedProductId == null) {
      setState(() => _error = 'Sélectionnez un produit à mettre aux enchères');
      return;
    }
    final price = double.tryParse(_priceCtrl.text.trim());
    final inc = double.tryParse(_incCtrl.text.trim());
    if (price == null || price <= 0) {
      setState(() => _error = 'Prix de départ invalide');
      return;
    }
    if (inc == null || inc <= 0) {
      setState(() => _error = 'Incrément minimum invalide');
      return;
    }
    setState(() { _submitting = true; _error = null; });
    try {
      await ref.read(zovaApiProvider).createAuction(
        productId: _selectedProductId!,
        startingPrice: price,
        minIncrement: inc,
        durationMinutes: _durationMinutes,
      );
      widget.onCreated();
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enchère créée avec succès !'), backgroundColor: ZovaColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceAll('ZovaApiException: ', '').replaceAll('Exception: ', '');
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom + MediaQuery.of(context).padding.bottom + 20;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
          ),
          const SizedBox(height: 16),
          const Text('Lancer une enchère live 🔨', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
          const SizedBox(height: 14),
          if (_loadingProducts)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator(color: _accentColor, strokeWidth: 2)),
            )
          else if (_products.isEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white12)),
              child: Row(
                children: [
                  const Icon(Icons.inventory_2_outlined, color: _accentColor, size: 20),
                  const SizedBox(width: 10),
                  const Expanded(child: Text('Aucun produit dans votre boutique.', style: TextStyle(color: Colors.white70, fontSize: 13))),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      context.push('/seller/products');
                    },
                    child: const Text('Ajouter', style: TextStyle(color: _accentColor, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            )
          else ...[
            DropdownButtonFormField<String>(
              value: _selectedProductId,
              dropdownColor: const Color(0xFF131320),
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Produit',
                labelStyle: const TextStyle(color: Colors.white60),
                filled: true,
                fillColor: const Color(0xFF131320),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1e1e2e))),
              ),
              items: _products.map((p) {
                final id = p['id']?.toString() ?? '';
                final name = p['name']?.toString() ?? p['title']?.toString() ?? 'Produit';
                return DropdownMenuItem(value: id, child: Text(name, overflow: TextOverflow.ellipsis));
              }).toList(),
              onChanged: (v) => setState(() => _selectedProductId = v),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _priceCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Prix de départ (\$)',
                      labelStyle: const TextStyle(color: Colors.white60),
                      filled: true,
                      fillColor: const Color(0xFF131320),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1e1e2e))),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _incCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Incrément min (\$)',
                      labelStyle: const TextStyle(color: Colors.white60),
                      filled: true,
                      fillColor: const Color(0xFF131320),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1e1e2e))),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: _durationMinutes,
              dropdownColor: const Color(0xFF131320),
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Durée',
                labelStyle: const TextStyle(color: Colors.white60),
                filled: true,
                fillColor: const Color(0xFF131320),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1e1e2e))),
              ),
              items: const [
                DropdownMenuItem(value: 15, child: Text('15 minutes')),
                DropdownMenuItem(value: 60, child: Text('1 heure')),
                DropdownMenuItem(value: 360, child: Text('6 heures')),
                DropdownMenuItem(value: 1440, child: Text('24 heures')),
              ],
              onChanged: (v) { if (v != null) setState(() => _durationMinutes = v); },
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(color: ZovaColors.error, fontSize: 12)),
          ],
          if (_products.isNotEmpty) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accentColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Démarrer l\'enchère', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AuctionCard extends StatefulWidget {
  final Map<String,dynamic> auction;
  final VoidCallback onTap;
  const _AuctionCard({required this.auction, required this.onTap});
  @override State<_AuctionCard> createState() => _AuctionCardState();
}

class _AuctionCardState extends State<_AuctionCard> with SingleTickerProviderStateMixin {
  Timer? _timer;
  Duration _remaining = Duration.zero;
  Duration _totalDuration = const Duration(hours: 1);
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat(reverse: true);
    _calcTotal();
    _calc();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) { if (mounted) setState(_calc); });
  }

  @override void dispose() { _timer?.cancel(); _pulseCtrl.dispose(); super.dispose(); }

  void _calcTotal() {
    try {
      final end = DateTime.parse(widget.auction['ends_at'] as String).toLocal();
      final startedAt = widget.auction['started_at'] as String?;
      final start = startedAt != null ? DateTime.parse(startedAt).toLocal() : end.subtract(const Duration(hours: 1));
      final total = end.difference(start);
      _totalDuration = total.inSeconds > 0 ? total : const Duration(hours: 1);
    } catch (_) { _totalDuration = const Duration(hours: 1); }
  }

  void _calc() {
    try {
      final end = DateTime.parse(widget.auction['ends_at'] as String).toLocal();
      final diff = end.difference(DateTime.now());
      _remaining = diff.isNegative ? Duration.zero : diff;
    } catch (_) { _remaining = Duration.zero; }
  }

  String _pad(int n) => n.toString().padLeft(2,'0');

  @override
  Widget build(BuildContext context) {
    final a = widget.auction;
    final price    = double.tryParse(a['current_price']?.toString()  ?? '0') ?? 0;
    final startP   = double.tryParse(a['starting_price']?.toString() ?? '0') ?? 0;
    final bids     = int.tryParse(a['bid_count']?.toString()         ?? '0') ?? 0;
    final title    = a['product_title'] as String? ?? a['title'] as String? ?? '';
    final seller   = a['seller_username'] as String? ?? '';
    final images   = a['product_images'];
    String? img;
    if (images is List && images.isNotEmpty) img = images[0] as String?;
    final isUrgent = _remaining.inMinutes < 30;
    final h = _remaining.inHours;
    final m = _remaining.inMinutes % 60;
    final s = _remaining.inSeconds % 60;

    return AnimatedBuilder(
      animation: _pulseCtrl,
      builder: (context, child) => GestureDetector(
      onTap: widget.onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF0E0E18),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: isUrgent
            ? _accentColor2.withOpacity(0.5 + _pulseCtrl.value * 0.3)
            : const Color(0xFF1e1e2e)),
          boxShadow: isUrgent ? [BoxShadow(color: _accentColor2.withOpacity(0.12 + _pulseCtrl.value * 0.1), blurRadius: 20)] : [],
        ),
        child: Row(children: [
          // Image
          ClipRRect(
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(18)),
            child: SizedBox(width: 110, height: 110,
              child: img != null
                ? Image.network(img, fit: BoxFit.cover, errorBuilder: (_,__,___) => Container(color: const Color(0xFF131320), child: const Center(child: Text('🛍️', style: TextStyle(fontSize: 32)))))
                : Container(color: const Color(0xFF131320), child: const Center(child: Text('🛍️', style: TextStyle(fontSize: 32))))),
          ),
          // Info
          Expanded(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700), maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Text('@$seller', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
            const SizedBox(height: 8),
            Row(children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Prix actuel', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 10)),
                ShaderMask(shaderCallback: (b) => const LinearGradient(colors: [_accentColor, _accentColor2]).createShader(b),
                  child: Text(CurrencyFormatter.format(price, currencyCode: (widget.auction['currency_code'] ?? 'USD').toString()), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Syne'))),
              ]),
              const Spacer(),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(8), border: Border.all(color: isUrgent ? _accentColor2.withOpacity(0.5) : Colors.white12)),
                  child: Text('${_pad(h)}:${_pad(m)}:${_pad(s)}',
                    style: TextStyle(color: isUrgent ? _accentColor2 : Colors.white70, fontSize: 12, fontWeight: FontWeight.w700, fontFamily: 'Syne'))),
                const SizedBox(height: 4),
                Text('$bids enchère${bids > 1 ? 's' : ''}', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 10)),
              ]),
            ]),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: _totalDuration.inSeconds > 0
                  ? (_remaining.inSeconds / _totalDuration.inSeconds).clamp(0.0, 1.0)
                  : 0,
                minHeight: 4,
                backgroundColor: Colors.white12,
                valueColor: AlwaysStoppedAnimation(isUrgent ? _accentColor2 : _accentColor),
              ),
            ),
          ]))),
        ]),
      ),
    ),
    );
  }
}

// ── Écran enchère individuelle ────────────────────────────────
class AuctionDetailScreen extends ConsumerStatefulWidget {
  final String auctionId;
  const AuctionDetailScreen({super.key, required this.auctionId});
  @override
  ConsumerState<AuctionDetailScreen> createState() => _AuctionDetailScreenState();
}

class _AuctionDetailScreenState extends ConsumerState<AuctionDetailScreen> {
  final _bidCtrl = TextEditingController();
  IO.Socket? _socket;
  Map<String,dynamic>? _auction;
  List<dynamic> _bids = [];
  bool _loading = true, _placing = false;
  String? _error, _success;
  double _currentPrice = 0;
  int _bidCount = 0;
  Duration _remaining = Duration.zero;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _connectSocket();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _bidCtrl.dispose();
    _socket?.emit('auction:leave', widget.auctionId);
    _socket?.disconnect();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final api = ref.read(zovaApiProvider);
      final data = await api.getAuctionDetail(widget.auctionId);
      if (mounted) setState(() {
        _auction = data;
        _bids = (data['bids'] as List?) ?? [];
        _currentPrice = double.tryParse(data['current_price']?.toString() ?? '0') ?? 0;
        _bidCount = int.tryParse(data['bid_count']?.toString() ?? '0') ?? 0;
        _loading = false;
      });
      _startTimer();
    } catch (e) { if (mounted) setState(() => _loading = false); }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_auction == null || !mounted) return;
      try {
        final end = DateTime.parse(_auction!['ends_at'] as String).toLocal();
        final diff = end.difference(DateTime.now());
        setState(() => _remaining = diff.isNegative ? Duration.zero : diff);
      } catch (_) {}
    });
  }

  Future<void> _connectSocket() async {
    try {
      final token = await SecureStorageService.instance.read(key: 'access_token');
      if (!mounted) return;
      _socket = IO.io(
        zovaSocketBaseUrl,
        IO.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .setAuth({'token': token ?? ''})
          .build(),
      );
      _socket!.onConnect((_) {
        _socket?.emit('auction:join', widget.auctionId);
      });
      _socket!.on('auction:bid', (data) {
        if (!mounted) return;
        final d = data as Map;
        setState(() {
          _currentPrice = double.tryParse(d['currentPrice']?.toString() ?? '0') ?? 0;
          _bidCount = int.tryParse(d['bidCount']?.toString() ?? '0') ?? 0;
          if (d['endsAt'] != null && _auction != null) {
            _auction!['ends_at'] = d['endsAt'].toString();
          }
          _bids.insert(0, {'bidder_username': d['bidder'], 'amount': d['amount'], 'created_at': d['timestamp']});
        });
        HapticFeedback.lightImpact();
      });
      _socket!.connect();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Connexion temps réel indisponible. Les enchères ne se mettront pas à jour automatiquement.'),
          backgroundColor: ZovaColors.error,
        ));
      }
    }
  }

  Future<void> _placeBid() async {
    final amount = double.tryParse(_bidCtrl.text.trim());
    if (amount == null) { setState(() => _error = 'Montant invalide'); return; }
    setState(() { _placing = true; _error = null; _success = null; });
    try {
      await ref.read(zovaApiProvider).placeBid(widget.auctionId, amount);
      _bidCtrl.clear();
      final cur = (_auction?['currency_code'] ?? 'USD').toString();
      setState(() { _success = '✅ Enchère placée ! ${CurrencyFormatter.format(amount, currencyCode: cur)}'; _placing = false; });
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) setState(() => _success = null);
    } catch (e) {
      if (mounted) setState(() { _error = e.toString().replaceAll('Exception: ', ''); _placing = false; });
    }
  }

  String _pad(int n) => n.toString().padLeft(2,'0');

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(backgroundColor: Color(0xFF06060E), body: Center(child: CircularProgressIndicator(color: _accentColor, strokeWidth: 2)));

    final images = _auction?['product_images'];
    String? img;
    if (images is List && images.isNotEmpty) img = images[0] as String?;
    final title    = _auction?['product_title'] as String? ?? _auction?['title'] as String? ?? '';
    final startP   = double.tryParse(_auction?['starting_price']?.toString() ?? '0') ?? 0;
    final minInc   = double.tryParse(_auction?['min_increment']?.toString()   ?? '1') ?? 1;
    final minNext  = _currentPrice + minInc;
    final seller   = _auction?['seller_username'] as String? ?? '';
    final winner   = _auction?['winner_username'] as String?;
    final cur      = (_auction?['currency_code'] ?? 'USD').toString();
    final h = _remaining.inHours;
    final m = _remaining.inMinutes % 60;
    final s = _remaining.inSeconds % 60;
    final isUrgent = _remaining.inMinutes < 10;
    final isEnded  = _remaining.inSeconds == 0;

    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: Column(children: [
        Expanded(child: CustomScrollView(slivers: [
          // App bar avec image
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: const Color(0xFF06060E),
            leading: GestureDetector(onTap: () => Navigator.pop(context),
              child: Container(margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18))),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(fit: StackFit.expand, children: [
                img != null
                  ? Image.network(img, fit: BoxFit.cover, errorBuilder: (_,__,___) => Container(decoration: const BoxDecoration(gradient: _auctionGradient)))
                  : Container(decoration: const BoxDecoration(gradient: _auctionGradient)),
                const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.transparent, Color(0xEE06060E)], begin: Alignment.topCenter, end: Alignment.bottomCenter))),
                // Countdown overlay
                Positioned(bottom: 16, left: 16, right: 16, child: Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isEnded ? Colors.grey.withOpacity(0.2) : (isUrgent ? _accentColor2.withOpacity(0.2) : Colors.black54),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isEnded ? Colors.grey.withOpacity(0.4) : (isUrgent ? _accentColor2.withOpacity(0.6) : Colors.white12)),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.timer_outlined, color: isEnded ? Colors.grey : (isUrgent ? _accentColor2 : Colors.white70), size: 16),
                      const SizedBox(width: 6),
                      Text(isEnded ? 'TERMINÉE' : '${_pad(h)}:${_pad(m)}:${_pad(s)}',
                        style: TextStyle(color: isEnded ? Colors.grey : (isUrgent ? _accentColor2 : Colors.white), fontSize: 16, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
                    ]),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
                    child: Text('$_bidCount enchère${_bidCount > 1 ? 's' : ''}', style: const TextStyle(color: Colors.white70, fontSize: 13))),
                ])),
              ]),
            ),
          ),

          SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.person_outline_rounded, color: ZovaColors.primary, size: 14),
              const SizedBox(width: 4),
              Text('@$seller', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12)),
            ]),
            const SizedBox(height: 20),

            // Prix animé
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [_accentColor.withOpacity(0.1), _accentColor2.withOpacity(0.05)]),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _accentColor.withOpacity(0.3)),
              ),
              child: Row(children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Prix actuel', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12)),
                  const SizedBox(height: 4),
                  ShaderMask(shaderCallback: (b) => const LinearGradient(colors: [_accentColor, _accentColor2]).createShader(b),
                    child: Text(CurrencyFormatter.format(_currentPrice, currencyCode: cur), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800, fontFamily: 'Syne'))),
                  Text('Départ: ${CurrencyFormatter.format(startP, currencyCode: cur)}', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
                ]),
                const Spacer(),
                if (winner != null) Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('Meilleur enchérisseur', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
                  const SizedBox(height: 4),
                  Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: ZovaColors.primary.withOpacity(0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: ZovaColors.primary.withOpacity(0.3))),
                    child: Text('@$winner', style: const TextStyle(color: ZovaColors.primary, fontSize: 12, fontWeight: FontWeight.w700))),
                ]),
              ]),
            ),

            const SizedBox(height: 20),

            // Historique enchères
            const Text('Historique des enchères', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            if (_bids.isEmpty) Center(child: Text('Aucune enchère pour le moment', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 13)))
            else ..._bids.take(10).map((b) {
              final bid = b as Map;
              final bidder = bid['bidder_username'] as String? ?? '';
              final amt = double.tryParse(bid['amount']?.toString() ?? '0') ?? 0;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1e1e2e))),
                child: Row(children: [
                  Container(width: 32, height: 32, decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
                    child: Center(child: Text(bidder.isNotEmpty ? bidder[0].toUpperCase() : '?', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)))),
                  const SizedBox(width: 10),
                  Text('@$bidder', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  ShaderMask(shaderCallback: (b) => const LinearGradient(colors: [_accentColor, _accentColor2]).createShader(b),
                    child: Text(CurrencyFormatter.format(amt, currencyCode: cur), style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800))),
                ]),
              );
            }),
            const SizedBox(height: 80),
          ]))),
        ])),

        // Input enchère
        if (!isEnded) Container(
          padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).padding.bottom + 16),
          decoration: const BoxDecoration(
            color: Color(0xFF0E0E18),
            border: Border(top: BorderSide(color: Color(0xFF1e1e2e))),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Trust & Escrow Guarantee strip
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF00E5A0).withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF00E5A0).withOpacity(0.3)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.verified_user_rounded, color: Color(0xFF00E5A0), size: 14),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Séquestre QR 100% garanti • Commission adjudication 8% incluse',
                      style: TextStyle(color: Color(0xFF00E5A0), fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),

            // 1-Tap Quick Bid Buttons (proportionnels à minInc)
            Row(
              children: [minInc, minInc * 2, minInc * 5, minInc * 10].map((step) {
                final stepLabel = step % 1 == 0 ? step.toStringAsFixed(0) : step.toStringAsFixed(2);
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        final newBid = _currentPrice + step;
                        _bidCtrl.text = newBid % 1 == 0 ? newBid.toStringAsFixed(0) : newBid.toStringAsFixed(2);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1B1B2C),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _accentColor.withOpacity(0.4)),
                        ),
                        child: Center(
                          child: Text(
                            '+\$$stepLabel',
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),

            if (_error != null) ...[
              Container(padding: const EdgeInsets.all(10), margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(color: ZovaColors.error.withOpacity(0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: ZovaColors.error.withOpacity(0.3))),
                child: Text(_error!, style: const TextStyle(color: ZovaColors.error, fontSize: 12))),
            ],
            if (_success != null) ...[
              Container(padding: const EdgeInsets.all(10), margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(color: ZovaColors.success.withOpacity(0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: ZovaColors.success.withOpacity(0.3))),
                child: Text(_success!, style: const TextStyle(color: ZovaColors.success, fontSize: 12))),
            ],
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Enchère min: ${CurrencyFormatter.format(minNext, currencyCode: cur)}', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
                const SizedBox(height: 4),
                TextField(
                  controller: _bidCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                  decoration: InputDecoration(
                    hintText: CurrencyFormatter.format(minNext, currencyCode: cur),
                    hintStyle: TextStyle(color: ZovaColors.text3Dark),
                    prefixText: '$cur ',
                    prefixStyle: const TextStyle(color: _accentColor, fontWeight: FontWeight.w700),
                    filled: true, fillColor: const Color(0xFF131320),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1e1e2e))),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1e1e2e))),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _accentColor, width: 1.5)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                ),
              ])),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: _placing ? null : _placeBid,
                child: Container(
                  height: 52, padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_accentColor, _accentColor2]),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(color: _accentColor2.withOpacity(0.4), blurRadius: 16, offset: const Offset(0,6))],
                  ),
                  child: Center(child: _placing
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Enchérir 🔨', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700))),
                ),
              ),
            ]),
          ]),
        )
        else Container(
          padding: EdgeInsets.fromLTRB(16, 14, 16, MediaQuery.of(context).padding.bottom + 16),
          decoration: const BoxDecoration(
            color: Color(0xFF0E0E18),
            border: Border(top: BorderSide(color: Color(0xFF1e1e2e))),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(
                          winner != null ? Icons.emoji_events_rounded : Icons.gavel_rounded,
                          color: winner != null ? const Color(0xFFFFD700) : Colors.grey,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          winner != null ? 'Adjugée à @$winner' : 'Enchère terminée',
                          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Prix final : ${CurrencyFormatter.format(_currentPrice, currencyCode: cur)}',
                      style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accentColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => context.push('/orders'),
                icon: const Icon(Icons.receipt_long_rounded, size: 18),
                label: Text(AppTranslations.text(context, 'orders', 'Mes commandes'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ),
            ],
          ),
        ),
      ]),
    );
  }
}
