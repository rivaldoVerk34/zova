import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/api/zova_api.dart';
import '../../../../core/utils/currency_formatter.dart';

class GroupDealScreen extends ConsumerStatefulWidget {
  final String productId;
  final String? existingDealId;
  const GroupDealScreen({super.key, required this.productId, this.existingDealId});

  @override
  ConsumerState<GroupDealScreen> createState() => _GroupDealScreenState();
}

class _GroupDealScreenState extends ConsumerState<GroupDealScreen> with TickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double> _pulse;
  Map<String, dynamic>? _deal;
  bool _loading = true;
  bool _joining = false;
  String? _error;
  Duration _remaining = Duration.zero;
  late final _api = ref.read(zovaApiProvider);

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
    _pulse = Tween<double>(begin: 1.0, end: 1.05).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _loadDeal();
  }

  Future<void> _loadDeal() async {
    try {
      if (widget.existingDealId != null) {
        final r = await _api.get('/group-deals/${widget.existingDealId}');
        setState(() { _deal = r.data['deal']; _loading = false; _updateTimer(); });
      } else {
        final r = await _api.get('/group-deals?product_id=${widget.productId}');
        final deals = r.data['deals'] as List;
        setState(() { _deal = deals.isNotEmpty ? deals.first : null; _loading = false; if (_deal != null) _updateTimer(); });
      }
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  void _updateTimer() {
    if (_deal == null) return;
    final exp = DateTime.tryParse(_deal!['expires_at'] ?? '');
    if (exp != null) setState(() => _remaining = exp.difference(DateTime.now()));
  }

  Future<void> _joinDeal() async {
    if (_deal == null) return;
    HapticFeedback.heavyImpact();
    setState(() => _joining = true);
    try {
      final r = await _api.post('/group-deals/${_deal!['id']}/join', data: {});
      setState(() { _joining = false; });
      if (!mounted) return;
      final cur = (_deal!['currency_code'] ?? 'XOF').toString();
      final currPrice = num.tryParse(r.data['current_price']?.toString() ?? '0') ?? 0;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: const Color(0xFF00FFD1),
        content: Text('✅ Rejoint ! Prix actuel: ${CurrencyFormatter.format(currPrice, currencyCode: cur)}', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
      ));
      _loadDeal();
    } catch (e) {
      setState(() { _joining = false; _error = e.toString(); });
    }
  }

  String _formatDuration(Duration d) {
    if (d.isNegative) return 'Expiré';
    final h = d.inHours.toString().padLeft(2,'0');
    final m = (d.inMinutes % 60).toString().padLeft(2,'0');
    final s = (d.inSeconds % 60).toString().padLeft(2,'0');
    return '$h:$m:$s';
  }

  @override
  void dispose() { _pulseCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0D18),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white), onPressed: () => context.pop()),
        title: ShaderMask(
          shaderCallback: (b) => const LinearGradient(colors: [Color(0xFF00FFD1), Color(0xFF7C3AED)]).createShader(b),
          child: const Text('Deal Groupé 👥', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20)),
        ),
      ),
      body: _loading
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF00FFD1)))
        : _deal == null
          ? _buildNoDeal()
          : _buildDeal(),
    );
  }

  Widget _buildNoDeal() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.group_add, color: Color(0xFF00FFD1), size: 64),
      const SizedBox(height: 16),
      const Text('Aucun deal actif', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      const Text('Soyez le premier à lancer un Deal Groupé !', style: TextStyle(color: Colors.white54, fontSize: 14)),
    ]),
  );

  Widget _buildDeal() {
    final count = (_deal!['participants_count'] as num?)?.toInt() ?? 0;
    final max = (_deal!['max_participants'] as num?)?.toInt() ?? 10;
    final cur = (_deal!['currency_code'] ?? 'XOF').toString();
    final price2 = num.tryParse(_deal!['price_2']?.toString() ?? '0') ?? 0;
    final price3 = num.tryParse(_deal!['price_3plus']?.toString() ?? '0') ?? 0;
    final original = num.tryParse(_deal!['original_price']?.toString() ?? '0') ?? 0;
    _updateTimer();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Countdown timer
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF1A0A2E), Color(0xFF0D1A2E)]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF00FFD1).withOpacity(0.3), width: 1),
          ),
          child: Column(children: [
            const Text('⏱ Expire dans', style: TextStyle(color: Colors.white54, fontSize: 12)),
            const SizedBox(height: 8),
            AnimatedBuilder(animation: _pulse, builder: (_, __) => Transform.scale(
              scale: _pulse.value,
              child: Text(_formatDuration(_remaining),
                style: const TextStyle(color: Color(0xFF00FFD1), fontSize: 36, fontWeight: FontWeight.w900, fontFamily: 'monospace')),
            )),
            const SizedBox(height: 16),
            // Progress bar
            ClipRRect(borderRadius: BorderRadius.circular(10), child: LinearProgressIndicator(
              value: max > 0 ? count / max : 0,
              backgroundColor: Colors.white10,
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF00FFD1)),
              minHeight: 12,
            )),
            const SizedBox(height: 8),
            Text('$count / $max participants', style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ]),
        ),
        const SizedBox(height: 20),
        // Price tiers
        const Text('🎯 Prix selon le groupe', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        _priceTile('1 personne', CurrencyFormatter.format(original, currencyCode: cur), active: count < 2, color: Colors.white38),
        _priceTile('2 personnes', CurrencyFormatter.format(price2, currencyCode: cur), active: count == 2, color: const Color(0xFF00FFD1)),
        _priceTile('3+ personnes', '${CurrencyFormatter.format(price3, currencyCode: cur)} 🔥', active: count >= 3, color: const Color(0xFFFF6B35)),
        const SizedBox(height: 28),
        if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child:
          Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 13))),
        SizedBox(width: double.infinity, child: ElevatedButton(
          onPressed: _joining ? null : _joinDeal,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 18),
            backgroundColor: const Color(0xFF00FFD1),
            foregroundColor: Colors.black,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          child: _joining
            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
            : const Text('👥 Rejoindre ce Deal', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
        )),
      ]),
    );
  }

  Widget _priceTile(String label, String price, {required bool active, required Color color}) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    decoration: BoxDecoration(
      color: active ? color.withOpacity(0.12) : Colors.white.withOpacity(0.04),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: active ? color : Colors.white12, width: active ? 1.5 : 1),
    ),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: TextStyle(color: active ? color : Colors.white54, fontWeight: FontWeight.w600)),
      Text(price, style: TextStyle(color: active ? color : Colors.white38, fontWeight: FontWeight.w900, fontSize: 16)),
    ]),
  );
}
