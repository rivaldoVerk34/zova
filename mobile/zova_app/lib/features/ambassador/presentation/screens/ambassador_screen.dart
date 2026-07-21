import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';
import 'package:share_plus/share_plus.dart';

final _ambassadorProvider = FutureProvider.autoDispose<Map<String,dynamic>>((ref) async {
  return ref.read(zovaApiProvider).getAmbassadorProfile();
});

final _leaderboardProvider = FutureProvider.autoDispose<List<dynamic>>((ref) async {
  return ref.read(zovaApiProvider).getAmbassadorLeaderboard();
});

class AmbassadorScreen extends ConsumerStatefulWidget {
  const AmbassadorScreen({super.key});
  @override ConsumerState<AmbassadorScreen> createState() => _AmbassadorScreenState();
}

class _AmbassadorScreenState extends ConsumerState<AmbassadorScreen> with SingleTickerProviderStateMixin {
  late TabController _tabs;
  final _codeCtrl = TextEditingController();
  bool _applying = false;
  String? _codeError, _codeSuccess;

  @override
  void initState() { super.initState(); _tabs = TabController(length: 3, vsync: this); }
  @override
  void dispose() { _tabs.dispose(); _codeCtrl.dispose(); super.dispose(); }

  Future<void> _applyCode() async {
    if (_codeCtrl.text.trim().isEmpty) return;
    setState(() { _applying = true; _codeError = null; _codeSuccess = null; });
    try {
      await ref.read(zovaApiProvider).useReferralCode(_codeCtrl.text.trim().toUpperCase());
      setState(() { _codeSuccess = '✅ Code appliqué ! Bienvenue dans le réseau ZOVA.'; _applying = false; });
      _codeCtrl.clear();
      ref.refresh(_ambassadorProvider);
    } catch (e) {
      setState(() { _codeError = e.toString().replaceAll('Exception: ', ''); _applying = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(_ambassadorProvider);
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: SafeArea(child: Column(children: [
        // Header
        Padding(padding: const EdgeInsets.fromLTRB(16,12,16,0), child: Row(children: [
          GestureDetector(onTap: () => Navigator.pop(context),
            child: Container(width:40,height:40,
              decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1e1e2e))),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18))),
          const SizedBox(width: 14),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ShaderMask(shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
              child: const Text('Programme Ambassadeur', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Syne'))),
            Text('Parraine & gagne des commissions', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
          ]),
        ])),

        // Tabs
        TabBar(
          controller: _tabs,
          indicatorColor: ZovaColors.primary, indicatorWeight: 2,
          labelColor: Colors.white, unselectedLabelColor: ZovaColors.text3Dark,
          labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          dividerColor: const Color(0xFF1e1e2e),
          tabs: const [Tab(text: 'Mon profil'), Tab(text: 'Filleuls'), Tab(text: 'Classement')],
        ),

        Expanded(child: async.when(
          loading: () => const Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2)),
          error: (_, __) => const Center(child: Text('Erreur', style: TextStyle(color: Colors.white))),
          data: (data) => TabBarView(controller: _tabs, children: [
            _ProfileTab(data: data, onApplyCode: _applyCode, codeCtrl: _codeCtrl, applying: _applying, codeError: _codeError, codeSuccess: _codeSuccess),
            _ReferralsTab(referrals: (data['referrals'] as List?) ?? []),
            _LeaderboardTab(),
          ]),
        )),
      ])),
    );
  }
}

// ── Profile Tab ───────────────────────────────────────────────
class _ProfileTab extends StatelessWidget {
  final Map<String,dynamic> data;
  final VoidCallback onApplyCode;
  final TextEditingController codeCtrl;
  final bool applying;
  final String? codeError, codeSuccess;
  const _ProfileTab({required this.data, required this.onApplyCode, required this.codeCtrl, required this.applying, this.codeError, this.codeSuccess});

  Map<String,dynamic> _tierInfo(String tier) {
    switch (tier) {
      case 'elite':   return {'emoji':'👑','label':'ELITE',   'color':const Color(0xFFFF6B00),'rate':'15%'};
      case 'gold':    return {'emoji':'🥇','label':'GOLD',    'color':ZovaColors.gold,        'rate':'12%'};
      case 'silver':  return {'emoji':'🥈','label':'SILVER',  'color':const Color(0xFFAAAAAA),'rate':'10%'};
      case 'bronze':  return {'emoji':'🥉','label':'BRONZE',  'color':const Color(0xFFCD7F32),'rate':'7%'};
      default:        return {'emoji':'🌱','label':'STARTER', 'color':ZovaColors.primary,     'rate':'5%'};
    }
  }

  @override
  Widget build(BuildContext context) {
    final tier      = data['tier']              as String? ?? 'starter';
    final code      = data['referral_code']     as String? ?? '';
    final referrals = int.tryParse(data['total_referrals']?.toString()  ?? '0') ?? 0;
    final active    = int.tryParse(data['active_referrals']?.toString() ?? '0') ?? 0;
    final commission= double.tryParse(data['total_commission']?.toString() ?? '0') ?? 0;
    final pending   = double.tryParse(data['pending_commission']?.toString() ?? '0') ?? 0;
    final rate      = double.tryParse(data['commission_rate']?.toString() ?? '5') ?? 5;
    final info      = _tierInfo(tier);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        // Tier card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [(info['color'] as Color).withOpacity(0.2), (info['color'] as Color).withOpacity(0.05)]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: (info['color'] as Color).withOpacity(0.4)),
          ),
          child: Column(children: [
            Text(info['emoji'] as String, style: const TextStyle(fontSize: 48)),
            const SizedBox(height: 8),
            Text('Ambassadeur ${info['label']}', style: TextStyle(color: info['color'] as Color, fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
            const SizedBox(height: 4),
            Text('Commission ${info['rate']} sur chaque vente de tes filleuls', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12), textAlign: TextAlign.center),
          ]),
        ),

        const SizedBox(height: 16),

        // Stats
        Row(children: [
          Expanded(child: _StatCard('👥', 'Filleuls', '$referrals', ZovaColors.primary)),
          const SizedBox(width: 10),
          Expanded(child: _StatCard('✅', 'Actifs', '$active', ZovaColors.success)),
          const SizedBox(width: 10),
          Expanded(child: _StatCard('💰', 'Gains', '\$${commission.toStringAsFixed(0)}', ZovaColors.gold)),
        ]),

        const SizedBox(height: 16),

        // Code de parrainage
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF1e1e2e))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Ton code de parrainage', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [ZovaColors.primary.withOpacity(0.15), ZovaColors.secondary.withOpacity(0.1)]),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: ZovaColors.primary.withOpacity(0.4)),
                ),
                child: Text(code, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, fontFamily: 'Syne', letterSpacing: 3)),
              )),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: code));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Code copié !'), backgroundColor: ZovaColors.primary));
                },
                child: Container(width: 48, height: 48,
                  decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.copy_rounded, color: Colors.white, size: 20)),
              ),
            ]),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => Share.share('Rejoins ZOVA avec mon code $code et gagne des réductions ! 🚀'),
              child: Container(
                width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1e1e2e))),
                child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.share_rounded, color: ZovaColors.primary, size: 18),
                  SizedBox(width: 8),
                  Text('Partager mon code', style: TextStyle(color: ZovaColors.primary, fontSize: 14, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
          ]),
        ),

        const SizedBox(height: 16),

        // Utiliser un code
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF1e1e2e))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Utiliser un code de parrainage', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(
                controller: codeCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: 2),
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  hintText: 'Ex: TEST9533',
                  hintStyle: TextStyle(color: ZovaColors.text3Dark, letterSpacing: 1),
                  filled: true, fillColor: const Color(0xFF131320),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1e1e2e))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1e1e2e))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.primary, width: 1.5)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                ),
              )),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: applying ? null : onApplyCode,
                child: Container(width: 48, height: 48,
                  decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(12)),
                  child: applying
                    ? const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)))
                    : const Icon(Icons.check_rounded, color: Colors.white, size: 22)),
              ),
            ]),
            if (codeError != null) ...[
              const SizedBox(height: 8),
              Text(codeError!, style: const TextStyle(color: ZovaColors.error, fontSize: 12)),
            ],
            if (codeSuccess != null) ...[
              const SizedBox(height: 8),
              Text(codeSuccess!, style: const TextStyle(color: ZovaColors.success, fontSize: 12)),
            ],
          ]),
        ),

        const SizedBox(height: 16),

        // Comment ça marche
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF1e1e2e))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Comment ça marche ?', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            _Step('1', 'Partage ton code avec tes amis', ZovaColors.primary),
            _Step('2', 'Ils s\'inscrivent avec ton code', ZovaColors.accent),
            _Step('3', 'Tu gagnes ${rate.toStringAsFixed(0)}% sur chaque vente', ZovaColors.success),
            _Step('4', 'Retire sur Mobile Money (MTN, Orange, Wave)', ZovaColors.gold),
          ]),
        ),
        const SizedBox(height: 24),
      ]),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String emoji, label, value; final Color color;
  const _StatCard(this.emoji, this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
    child: Column(children: [
      Text(emoji, style: const TextStyle(fontSize: 22)),
      const SizedBox(height: 6),
      Text(value, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
      Text(label, style: TextStyle(color: ZovaColors.text3Dark, fontSize: 10)),
    ]),
  );
}

class _Step extends StatelessWidget {
  final String num, text; final Color color;
  const _Step(this.num, this.text, this.color);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(children: [
      Container(width: 26, height: 26, decoration: BoxDecoration(color: color.withOpacity(0.15), shape: BoxShape.circle, border: Border.all(color: color.withOpacity(0.4))),
        child: Center(child: Text(num, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800)))),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 13))),
    ]),
  );
}

// ── Referrals Tab ─────────────────────────────────────────────
class _ReferralsTab extends StatelessWidget {
  final List<dynamic> referrals;
  const _ReferralsTab({required this.referrals});

  @override
  Widget build(BuildContext context) {
    if (referrals.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Text('👥', style: TextStyle(fontSize: 56)),
      const SizedBox(height: 16),
      const Text('Aucun filleul encore', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      Text('Partage ton code pour commencer', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 13)),
    ]));

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: referrals.length,
      itemBuilder: (_, i) {
        final r = referrals[i] as Map;
        final username = r['referred_username'] as String? ?? '';
        final status   = r['status']           as String? ?? 'pending';
        final joined   = r['joined_at']        as String? ?? '';
        final isActive = status == 'active';
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
          child: Row(children: [
            Container(width: 42, height: 42, decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
              child: Center(child: Text(username.isNotEmpty ? username[0].toUpperCase() : '?', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('@$username', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
              Text('Rejoint le ${_formatDate(joined)}', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
            ])),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isActive ? ZovaColors.success.withOpacity(0.1) : ZovaColors.text3Dark.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isActive ? ZovaColors.success.withOpacity(0.3) : ZovaColors.text3Dark.withOpacity(0.3)),
              ),
              child: Text(isActive ? 'Actif' : 'En attente', style: TextStyle(color: isActive ? ZovaColors.success : ZovaColors.text3Dark, fontSize: 11, fontWeight: FontWeight.w600)),
            ),
          ]),
        );
      },
    );
  }

  String _formatDate(String iso) {
    if (iso.isEmpty) return '';
    try {
      final d = DateTime.parse(iso).toLocal();
      return '${d.day}/${d.month}/${d.year}';
    } catch (_) { return ''; }
  }
}

// ── Leaderboard Tab ───────────────────────────────────────────
class _LeaderboardTab extends ConsumerWidget {
  const _LeaderboardTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_leaderboardProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2)),
      error: (_, __) => const Center(child: Text('Erreur', style: TextStyle(color: Colors.white))),
      data: (list) => ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        itemBuilder: (_, i) {
          final a = list[i] as Map;
          final username   = a['username']         as String? ?? '';
          final tier       = a['tier']             as String? ?? 'starter';
          final referrals  = int.tryParse(a['total_referrals']?.toString()  ?? '0') ?? 0;
          final commission = double.tryParse(a['total_commission']?.toString() ?? '0') ?? 0;
          final medals = ['🥇','🥈','🥉'];
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: i < 3 ? ZovaColors.primary.withOpacity(0.05) : const Color(0xFF0E0E18),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: i < 3 ? ZovaColors.primary.withOpacity(0.2) : const Color(0xFF1e1e2e)),
            ),
            child: Row(children: [
              Text(i < 3 ? medals[i] : '${i+1}', style: TextStyle(fontSize: i < 3 ? 24 : 16, color: i < 3 ? null : ZovaColors.text3Dark, fontWeight: FontWeight.w700)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('@$username', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                Text('$referrals filleuls · Tier $tier', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
              ])),
              Text('\$${commission.toStringAsFixed(0)}', style: TextStyle(color: ZovaColors.gold, fontSize: 16, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
            ]),
          );
        },
      ),
    );
  }
}

