import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

/// Écran de résolution des litiges escrow — réservé aux modérateurs/admins.
/// L'accès est déjà filtré côté backend (requireRole), et le lien vers cet écran
/// n'est visible que si l'utilisateur a le bon rôle (voir router).
class AdminDisputesScreen extends ConsumerStatefulWidget {
  const AdminDisputesScreen({super.key});
  @override
  ConsumerState<AdminDisputesScreen> createState() => _AdminDisputesScreenState();
}

class _AdminDisputesScreenState extends ConsumerState<AdminDisputesScreen> {
  List<dynamic> _disputes = [];
  bool _loading = true;
  String? _error;
  String? _resolvingId;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() { _loading = true; _error = null; });
    try {
      final api = ref.read(zovaApiProvider);
      final disputes = await api.listDisputes();
      if (mounted) setState(() { _disputes = disputes; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = 'Erreur chargement litiges: $e'; _loading = false; });
    }
  }

  Future<void> _resolve(String holdId, String decision) async {
    setState(() => _resolvingId = holdId);
    try {
      final api = ref.read(zovaApiProvider);
      await api.resolveDispute(holdId, decision);
      await _fetch();
    } catch (e) {
      if (mounted) setState(() => _error = 'Erreur résolution: $e');
    } finally {
      if (mounted) setState(() => _resolvingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(children: [
              GestureDetector(
                onTap: () => context.pop(),
                child: Container(width: 40, height: 40,
                  decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20)),
              ),
              const SizedBox(width: 16),
              const Text('Litiges en attente', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, fontFamily: 'Syne')),
            ]),
          ),
          Expanded(child: _buildBody()),
        ]),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: ZovaColors.primary));
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline_rounded, color: Colors.white54, size: 40),
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.white70), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            TextButton(onPressed: _fetch, child: const Text('Réessayer')),
          ]),
        ),
      );
    }
    if (_disputes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.check_circle_outline_rounded, color: Colors.white38, size: 40),
            const SizedBox(height: 12),
            Text('Aucun litige en attente', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14)),
          ]),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetch,
      color: ZovaColors.primary,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _disputes.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final d = _disputes[index] as Map<String, dynamic>;
          final holdId = d['id']?.toString() ?? '';
          final resolving = _resolvingId == holdId;

          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0E0E18),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF1e1e2e)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text('Commande ${d['order_number'] ?? d['order_id']}',
                    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                ),
                Text('${d['amount']} \$', style: const TextStyle(color: ZovaColors.primary, fontSize: 14, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 8),
              Text('Total commande: ${d['total_amount']} \$', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12)),
              const SizedBox(height: 14),
              if (resolving)
                const Center(child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: ZovaColors.primary)),
                ))
              else
                Row(children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _resolve(holdId, 'release'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: ZovaColors.success.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: ZovaColors.success.withOpacity(0.4)),
                        ),
                        child: Center(child: Text('Rejeter (libérer vendeur)',
                          style: TextStyle(color: ZovaColors.success, fontSize: 12, fontWeight: FontWeight.w600),
                          textAlign: TextAlign.center)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _resolve(holdId, 'refund'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: ZovaColors.error.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: ZovaColors.error.withOpacity(0.4)),
                        ),
                        child: Center(child: Text('Valider (rembourser acheteur)',
                          style: TextStyle(color: ZovaColors.error, fontSize: 12, fontWeight: FontWeight.w600),
                          textAlign: TextAlign.center)),
                      ),
                    ),
                  ),
                ]),
            ]),
          );
        },
      ),
    );
  }
}
