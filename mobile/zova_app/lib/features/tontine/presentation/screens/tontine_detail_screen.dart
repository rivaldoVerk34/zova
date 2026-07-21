import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

class TontineDetailScreen extends ConsumerStatefulWidget {
  final String tontineId;
  const TontineDetailScreen({super.key, required this.tontineId});
  @override
  ConsumerState<TontineDetailScreen> createState() => _TontineDetailScreenState();
}

class _TontineDetailScreenState extends ConsumerState<TontineDetailScreen> {
  Map<String, dynamic>? _tontine;
  bool _loading = true;
  bool _joining = false;
  String? _error;
  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) { if (mounted) setState(_calcRemaining); });
  }

  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  void _calcRemaining() {
    try {
      final end = DateTime.parse(_tontine?['expires_at'] as String).toLocal();
      final diff = end.difference(DateTime.now());
      _remaining = diff.isNegative ? Duration.zero : diff;
    } catch (_) { _remaining = Duration.zero; }
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final api = ref.read(zovaApiProvider);
      final data = await api.getGroupOrder(widget.tontineId);
      if (mounted) setState(() {
        _tontine = data;
        _calcRemaining();
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { _error = 'Impossible de charger cette tontine'; _loading = false; });
    }
  }

  Future<void> _join() async {
    setState(() => _joining = true);
    try {
      final api = ref.read(zovaApiProvider);
      final result = await api.joinGroupOrder(widget.tontineId, 'mobile_money');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(result['message']?.toString() ?? 'Paiement confirmé !'),
          backgroundColor: const Color(0xFF00D4AA),
        ));
        _load();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: ZovaColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  String _pad(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF06060E),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('Détail de la tontine', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: _loading
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF00D4AA), strokeWidth: 2))
        : _error != null
          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(_error!, style: const TextStyle(color: Colors.white)),
              const SizedBox(height: 12),
              GestureDetector(onTap: _load, child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(10)),
                child: const Text('Réessayer', style: TextStyle(color: Colors.white)),
              )),
            ]))
          : _buildContent(),
    );
  }

  Widget _buildContent() {
    final t = _tontine!;
    final title = t['product_title']?.toString() ?? t['title']?.toString() ?? '';
    final organizer = t['organizer_username']?.toString() ?? '';
    final current = int.tryParse(t['current_members']?.toString() ?? '0') ?? 0;
    final target = int.tryParse(t['target_members']?.toString() ?? '1') ?? 1;
    final amtPerMember = double.tryParse(t['amount_per_member']?.toString() ?? '0') ?? 0;
    final total = double.tryParse(t['total_amount']?.toString() ?? '0') ?? 0;
    final status = t['status']?.toString() ?? 'open';
    final members = (t['members'] as List?) ?? [];
    final progress = target > 0 ? current / target : 0.0;
    final h = _remaining.inHours;
    final m = _remaining.inMinutes % 60;
    final s = _remaining.inSeconds % 60;
    final isFull = current >= target;
    final isExpired = _remaining == Duration.zero && status == 'open';
    final canJoin = !isFull && !isExpired && status == 'open';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
        const SizedBox(height: 6),
        Row(children: [
          const Icon(Icons.person_outline_rounded, color: ZovaColors.primary, size: 14),
          const SizedBox(width: 4),
          Text('Organisé par @$organizer', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12)),
        ]),

        const SizedBox(height: 20),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF1e1e2e))),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.timer_outlined, color: Color(0xFF00D4AA), size: 18),
              const SizedBox(width: 8),
              Text(
                status != 'open' ? _statusLabel(status) : '${_pad(h)}:${_pad(m)}:${_pad(s)} restant',
                style: const TextStyle(color: Color(0xFF00D4AA), fontSize: 16, fontWeight: FontWeight.w700, fontFamily: 'Syne'),
              ),
            ]),
            const SizedBox(height: 14),
            ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(
              value: progress, minHeight: 8,
              backgroundColor: const Color(0xFF1e1e2e),
              valueColor: const AlwaysStoppedAnimation(Color(0xFF00D4AA)),
            )),
            const SizedBox(height: 8),
            Text('$current / $target membres', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
          ]),
        ),

        const SizedBox(height: 16),

        Row(children: [
          Expanded(child: _InfoCard(label: 'Ta part', value: '${amtPerMember.toStringAsFixed(0)} FCFA', color: const Color(0xFF00D4AA))),
          const SizedBox(width: 10),
          Expanded(child: _InfoCard(label: 'Total produit', value: '${total.toStringAsFixed(0)} FCFA', color: Colors.white)),
        ]),

        const SizedBox(height: 20),

        const Text('Membres', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),

        if (members.isEmpty)
          Text('Aucun membre pour le moment', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 13))
        else
          ...members.map((m) {
            final mm = m as Map<String, dynamic>;
            final username = mm['username']?.toString() ?? '';
            final mStatus = mm['status']?.toString() ?? 'pending';
            final isPaid = mStatus == 'paid';
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1e1e2e))),
              child: Row(children: [
                Container(width: 34, height: 34, decoration: BoxDecoration(
                  gradient: isPaid ? const LinearGradient(colors: [Color(0xFF00D4AA), Color(0xFF00A878)]) : null,
                  color: isPaid ? null : const Color(0xFF1e1e2e),
                  shape: BoxShape.circle,
                ), child: Center(child: Text(username.isNotEmpty ? username[0].toUpperCase() : '?', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)))),
                const SizedBox(width: 10),
                Expanded(child: Text('@$username', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: (isPaid ? const Color(0xFF00D4AA) : ZovaColors.text3Dark).withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                  child: Text(isPaid ? 'Payé' : 'En attente', style: TextStyle(color: isPaid ? const Color(0xFF00D4AA) : ZovaColors.text3Dark, fontSize: 11, fontWeight: FontWeight.w600)),
                ),
              ]),
            );
          }),

        const SizedBox(height: 24),

        if (canJoin)
          GestureDetector(
            onTap: _joining ? null : _join,
            child: Container(
              width: double.infinity, height: 52,
              decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF00D4AA), Color(0xFF00A878)]), borderRadius: BorderRadius.circular(14)),
              child: Center(child: _joining
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Text('Rejoindre et payer ma part', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700))),
            ),
          )
        else
          Container(
            width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(14)),
            child: Center(child: Text(_statusLabel(status), style: TextStyle(color: ZovaColors.text3Dark, fontWeight: FontWeight.w600))),
          ),

        const SizedBox(height: 24),
      ]),
    );
  }

  String _statusLabel(String status) => switch (status) {
    'funded' => '🎉 Tontine complète — commande passée',
    'expired' => 'Tontine expirée',
    'cancelled' => 'Tontine annulée',
    _ => 'Fermée',
  };
}

class _InfoCard extends StatelessWidget {
  final String label, value;
  final Color color;
  const _InfoCard({required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
      const SizedBox(height: 4),
      Text(value, style: TextStyle(color: color, fontSize: 17, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
    ]),
  );
}
