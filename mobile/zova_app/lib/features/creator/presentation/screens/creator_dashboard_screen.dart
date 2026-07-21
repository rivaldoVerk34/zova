import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';
import '../../../../core/providers/auth_provider.dart';

class CreatorDashboardScreen extends ConsumerStatefulWidget {
  const CreatorDashboardScreen({super.key});
  @override ConsumerState<CreatorDashboardScreen> createState() => _CreatorDashboardScreenState();
}

class _CreatorDashboardScreenState extends ConsumerState<CreatorDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  Map<String,dynamic>? _profile;
  Map<String,dynamic>? _wallet;
  List<dynamic> _videos = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() { _tabCtrl.dispose(); super.dispose(); }

  Future<void> _load() async {
    try {
      final api = ref.read(zovaApiProvider);
      final user = ref.read(authStateProvider);
      final results = await Future.wait([
        api.getMyProfile().catchError((_) => <String,dynamic>{}),
        api.getWallet().catchError((_) => <String,dynamic>{}),
        api.getUserVideos(user?.username ?? '').catchError((_) => <dynamic>[]),
      ]);
      if (mounted) setState(() {
        _profile = results[0] as Map<String,dynamic>?;
        _wallet  = results[1] as Map<String,dynamic>?;
        _videos  = (results[2] as List?) ?? [];
        _loading = false;
      });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: _loading
        ? const Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2))
        : NestedScrollView(
            headerSliverBuilder: (_, __) => [
              SliverToBoxAdapter(child: _DashboardHeader(profile: _profile, wallet: _wallet, user: user)),
              SliverPersistentHeader(
                pinned: true,
                delegate: _TabDelegate(TabBar(
                  controller: _tabCtrl,
                  indicatorColor: ZovaColors.primary,
                  indicatorWeight: 2,
                  labelColor: Colors.white,
                  unselectedLabelColor: ZovaColors.text3Dark,
                  labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  tabs: const [Tab(text: '📊 Vue d\'ensemble'), Tab(text: '🎬 Vidéos'), Tab(text: '💰 Revenus')],
                )),
              ),
            ],
            body: TabBarView(controller: _tabCtrl, children: [
              _OverviewTab(profile: _profile, videos: _videos),
              _VideosTab(videos: _videos),
              _RevenueTab(wallet: _wallet, profile: _profile),
            ]),
          ),
    );
  }
}

// ── Header dashboard ──────────────────────────────────────────
class _DashboardHeader extends StatelessWidget {
  final Map<String,dynamic>? profile;
  final Map<String,dynamic>? wallet;
  final AuthUser? user;
  const _DashboardHeader({required this.profile, required this.wallet, required this.user});

  @override
  Widget build(BuildContext context) {
    final followers = int.tryParse(profile?['followers_count']?.toString() ?? '0') ?? 0;
    final views     = int.tryParse(profile?['total_views']?.toString()     ?? '0') ?? 0;
    final likes     = int.tryParse(profile?['total_likes']?.toString()     ?? '0') ?? 0;
    final videos    = int.tryParse(profile?['videos_count']?.toString()    ?? '0') ?? 0;
    final balance   = double.tryParse(wallet?['balance']?.toString()       ?? '0') ?? 0;
    final revenue   = double.tryParse(profile?['total_revenue']?.toString() ?? '0') ?? 0;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFF12102A), const Color(0xFF06060E)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
      ),
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 12, left: 16, right: 16, bottom: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // Header
        Row(children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(width: 38, height: 38,
              decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFF1e1e2e))),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16)),
          ),
          const SizedBox(width: 12),
          const Text('Dashboard Créateur', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, fontFamily: 'Syne')),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(20)),
            child: const Row(children: [
              Icon(Icons.verified_rounded, color: Colors.white, size: 13),
              SizedBox(width: 4),
              Text('Créateur', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
            ]),
          ),
        ]),

        const SizedBox(height: 20),

        // Bonjour
        Text('Bonjour, @${user?.username ?? 'créateur'} 👋',
          style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
        const SizedBox(height: 4),
        Text('Voici tes performances aujourd\'hui', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13)),

        const SizedBox(height: 20),

        // Portefeuille principal
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF7B4DFF), Color(0xFF5B2FDF)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.4), blurRadius: 24, offset: const Offset(0, 8))],
          ),
          child: Column(children: [
            Row(children: [
              const Text('Solde disponible', style: TextStyle(color: Colors.white70, fontSize: 13)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(8)),
                child: const Text('USD', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600)),
              ),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Text('\$${balance.toStringAsFixed(2)}',
                style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800, fontFamily: 'Syne', letterSpacing: -1)),
              const Spacer(),
              GestureDetector(
                onTap: () => _showWithdrawSheet(context, balance),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: const Text('Retirer', style: TextStyle(color: ZovaColors.primary, fontSize: 13, fontWeight: FontWeight.w700)),
                ),
              ),
            ]),
            const SizedBox(height: 16),
            Row(children: [
  _WalletStat('Revenus totaux', '\$${revenue.toStringAsFixed(0)}'),
  Container(width: 1, height: 30, color: Colors.white24),
  _WalletStat('Ce mois', '\$0.00'),
  Container(width: 1, height: 30, color: Colors.white24),  // ← AJOUTEZ ), ici
  _WalletStat('En attente', '\$0.00'),
]),
          ]),
        ),

        const SizedBox(height: 16),

        // Stats rapides
        Row(children: [
          _QuickStat('👥', _fmt(followers), 'Abonnés', ZovaColors.primary),
          const SizedBox(width: 10),
          _QuickStat('👁️', _fmt(views),    'Vues',    ZovaColors.accent),
          const SizedBox(width: 10),
          _QuickStat('❤️', _fmt(likes),    'Likes',   Colors.red),
          const SizedBox(width: 10),
          _QuickStat('🎬', '$videos',      'Vidéos',  ZovaColors.secondary),
        ]),
      ]),
    );
  }

  void _showWithdrawSheet(BuildContext context, double balance) => showModalBottomSheet(
    context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
    builder: (_) => Container(
      decoration: const BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).padding.bottom + 24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFF1e1e2e), borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 20),
        const Text('Retirer mes gains', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, fontFamily: 'Syne')),
        const SizedBox(height: 8),
        Text('Solde disponible : \$${balance.toStringAsFixed(2)}', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13)),
        const SizedBox(height: 24),
        _WithdrawOption('📱', 'MTN Mobile Money', 'Retrait en 24h', const Color(0xFFFFCC00)),
        const SizedBox(height: 10),
        _WithdrawOption('🟠', 'Orange Money',     'Retrait en 24h', const Color(0xFFFF6600)),
        const SizedBox(height: 10),
        _WithdrawOption('💙', 'Wave',             'Retrait instantané', const Color(0xFF1E90FF)),
        const SizedBox(height: 10),
        _WithdrawOption('🏦', 'Virement bancaire','Retrait en 3-5 jours', ZovaColors.primary),
        const SizedBox(height: 20),
        if (balance < 10) Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: ZovaColors.warning.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: ZovaColors.warning.withOpacity(0.3))),
          child: const Row(children: [
            Icon(Icons.info_outline_rounded, color: ZovaColors.warning, size: 16),
            SizedBox(width: 8),
            Expanded(child: Text('Minimum de retrait : \$10.00', style: TextStyle(color: ZovaColors.warning, fontSize: 12))),
          ]),
        ),
      ]),
    ),
  );

  String _fmt(int n) {
    if (n >= 1000000) return '${(n/1000000).toStringAsFixed(1)}M';
    if (n >= 1000)    return '${(n/1000).toStringAsFixed(1)}K';
    return '$n';
  }
}

class _WithdrawOption extends StatelessWidget {
  final String emoji, label, desc; final Color color;
  const _WithdrawOption(this.emoji, this.label, this.desc, this.color);
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => Navigator.pop(context),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
      child: Row(children: [
        Container(width: 44, height: 44, decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
          child: Center(child: Text(emoji, style: const TextStyle(fontSize: 22)))),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
          Text(desc,  style: TextStyle(color: ZovaColors.text2Dark, fontSize: 11)),
        ]),
        const Spacer(),
        const Icon(Icons.arrow_forward_ios_rounded, color: ZovaColors.text3Dark, size: 14),
      ]),
    ),
  );
}

class _WalletStat extends StatelessWidget {
  final String label, value;
  const _WalletStat(this.label, this.value);
  @override
  Widget build(BuildContext context) => Expanded(child: Column(children: [
    Text(value, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700, fontFamily: 'Syne')),
    Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
  ]));
}

class _QuickStat extends StatelessWidget {
  final String emoji, value, label; final Color color;
  const _QuickStat(this.emoji, this.value, this.label, this.color);
  @override
  Widget build(BuildContext context) => Expanded(child: Container(
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: BoxDecoration(
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: color.withOpacity(0.2)),
    ),
    child: Column(children: [
      Text(emoji, style: const TextStyle(fontSize: 20)),
      const SizedBox(height: 4),
      Text(value, style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
      Text(label, style: TextStyle(color: ZovaColors.text3Dark, fontSize: 10)),
    ]),
  ));
}

// ── Tab Vue d'ensemble ────────────────────────────────────────
class _OverviewTab extends StatelessWidget {
  final Map<String,dynamic>? profile;
  final List<dynamic> videos;
  const _OverviewTab({required this.profile, required this.videos});

  @override
  Widget build(BuildContext context) {
    final views = int.tryParse(profile?['total_views']?.toString() ?? '0') ?? 0;
    final likes = int.tryParse(profile?['total_likes']?.toString() ?? '0') ?? 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // Graphique simulé
        const Text('Performance 7 derniers jours', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Container(
          height: 180,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF1e1e2e))),
          child: Column(children: [
            Row(children: [
              _ChartLegend(ZovaColors.primary,    'Vues'),
              const SizedBox(width: 16),
              _ChartLegend(ZovaColors.secondary,  'Likes'),
              const SizedBox(width: 16),
              _ChartLegend(ZovaColors.accent,     'Abonnés'),
            ]),
            const SizedBox(height: 16),
            Expanded(child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _Bar(0.4,  ZovaColors.primary,   'Lun'),
                _Bar(0.7,  ZovaColors.primary,   'Mar'),
                _Bar(0.5,  ZovaColors.primary,   'Mer'),
                _Bar(0.9,  ZovaColors.primary,   'Jeu'),
                _Bar(0.6,  ZovaColors.primary,   'Ven'),
                _Bar(0.85, ZovaColors.primary,   'Sam'),
                _Bar(1.0,  ZovaColors.secondary, 'Auj'),
              ],
            )),
          ]),
        ),

        const SizedBox(height: 20),

        // Métriques clés
        const Text('Métriques clés', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1.5,
          children: [
            _MetricCard('👁️', 'Vues totales',      _fmt(views),          '+12%', ZovaColors.primary,   true),
            _MetricCard('❤️', 'Likes totaux',       _fmt(likes),          '+8%',  Colors.red,           true),
            _MetricCard('💬', 'Commentaires',        '${videos.length * 3}','+5%', ZovaColors.accent,    true),
            _MetricCard('📤', 'Partages',            '${videos.length * 2}','+15%',ZovaColors.secondary, true),
          ],
        ),

        const SizedBox(height: 20),

        // Conseils croissance
        const Text('💡 Conseils pour grandir', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        _TipCard('🕐', 'Poste entre 18h-21h', 'C\'est l\'heure de pointe sur ZOVA', ZovaColors.primary),
        _TipCard('🏷️', 'Utilise 5-10 hashtags', 'Augmente ta portée de 40%', ZovaColors.accent),
        _TipCard('🎬', 'Vidéos de 15-30 secondes', 'Meilleur taux de complétion', ZovaColors.secondary),
        _TipCard('💬', 'Réponds aux commentaires', 'Booste l\'engagement de 25%', ZovaColors.gold),
      ]),
    );
  }

  String _fmt(int n) {
    if (n >= 1000000) return '${(n/1000000).toStringAsFixed(1)}M';
    if (n >= 1000)    return '${(n/1000).toStringAsFixed(1)}K';
    return '$n';
  }
}

class _ChartLegend extends StatelessWidget {
  final Color color; final String label;
  const _ChartLegend(this.color, this.label);
  @override
  Widget build(BuildContext context) => Row(children: [
    Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
    const SizedBox(width: 4),
    Text(label, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 11)),
  ]);
}

class _Bar extends StatelessWidget {
  final double height; final Color color; final String label;
  const _Bar(this.height, this.color, this.label);
  @override
  Widget build(BuildContext context) => Column(mainAxisAlignment: MainAxisAlignment.end, children: [
    Container(
      width: 28,
      height: 90 * height,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [color, color.withOpacity(0.5)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
      ),
    ),
    const SizedBox(height: 4),
    Text(label, style: TextStyle(color: ZovaColors.text3Dark, fontSize: 9)),
  ]);
}

class _MetricCard extends StatelessWidget {
  final String emoji, label, value, change; final Color color; final bool positive;
  const _MetricCard(this.emoji, this.label, this.value, this.change, this.color, this.positive);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(color: (positive ? ZovaColors.success : ZovaColors.error).withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
          child: Text(change, style: TextStyle(color: positive ? ZovaColors.success : ZovaColors.error, fontSize: 10, fontWeight: FontWeight.w600)),
        ),
      ]),
      const Spacer(),
      Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
      Text(label, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 11)),
    ]),
  );
}

class _TipCard extends StatelessWidget {
  final String emoji, title, desc; final Color color;
  const _TipCard(this.emoji, this.title, this.desc, this.color);
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: color.withOpacity(0.05),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: color.withOpacity(0.2)),
    ),
    child: Row(children: [
      Text(emoji, style: const TextStyle(fontSize: 24)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
        Text(desc,  style: TextStyle(color: ZovaColors.text2Dark, fontSize: 11)),
      ])),
      Icon(Icons.arrow_forward_ios_rounded, color: color.withOpacity(0.5), size: 12),
    ]),
  );
}

// ── Tab Vidéos ────────────────────────────────────────────────
class _VideosTab extends StatelessWidget {
  final List<dynamic> videos;
  const _VideosTab({required this.videos});

  @override
  Widget build(BuildContext context) {
    if (videos.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Text('🎬', style: TextStyle(fontSize: 48)),
      const SizedBox(height: 12),
      const Text('Aucune vidéo publiée', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
      const SizedBox(height: 24),
      GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(12)),
          child: const Text('Publier ma première vidéo', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
      ),
    ]));

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: videos.length,
      itemBuilder: (_, i) {
        final v      = videos[i] as Map<String,dynamic>;
        final title  = v['title']         as String? ?? '';
        final views  = int.tryParse(v['views_count']?.toString()    ?? '0') ?? 0;
        final likes  = int.tryParse(v['likes_count']?.toString()    ?? '0') ?? 0;
        final comments = int.tryParse(v['comments_count']?.toString() ?? '0') ?? 0;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF1e1e2e))),
          child: Row(children: [
            // Miniature
            Container(width: 64, height: 64,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF1a0533), Color(0xFF0d1a2e)]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(child: Icon(Icons.play_circle_outline_rounded, color: Colors.white54, size: 28))),
            const SizedBox(width: 12),
            // Infos
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600, height: 1.3)),
              const SizedBox(height: 8),
              Row(children: [
                _VideoStat(Icons.play_arrow_rounded, Colors.white54, _fmt(views)),
                const SizedBox(width: 12),
                _VideoStat(Icons.favorite_rounded,   Colors.red,     _fmt(likes)),
                const SizedBox(width: 12),
                _VideoStat(Icons.comment_rounded,    ZovaColors.accent, '$comments'),
              ]),
            ])),
            // Actions
            PopupMenuButton(
              icon: const Icon(Icons.more_vert_rounded, color: ZovaColors.text2Dark),
              color: const Color(0xFF131320),
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'stats',  child: Text('Statistiques', style: TextStyle(color: Colors.white))),
                const PopupMenuItem(value: 'edit',   child: Text('Modifier',     style: TextStyle(color: Colors.white))),
                const PopupMenuItem(value: 'delete', child: Text('Supprimer',    style: TextStyle(color: ZovaColors.error))),
              ],
            ),
          ]),
        );
      },
    );
  }

  String _fmt(int n) => n >= 1000 ? '${(n/1000).toStringAsFixed(1)}K' : '$n';
}

class _VideoStat extends StatelessWidget {
  final IconData icon; final Color color; final String value;
  const _VideoStat(this.icon, this.color, this.value);
  @override
  Widget build(BuildContext context) => Row(children: [
    Icon(icon, color: color, size: 13),
    const SizedBox(width: 3),
    Text(value, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 11)),
  ]);
}

// ── Tab Revenus ───────────────────────────────────────────────
class _RevenueTab extends StatelessWidget {
  final Map<String,dynamic>? wallet;
  final Map<String,dynamic>? profile;
  const _RevenueTab({required this.wallet, required this.profile});

  @override
  Widget build(BuildContext context) {
    final balance  = double.tryParse(wallet?['balance']?.toString()        ?? '0') ?? 0;
    final revenue  = double.tryParse(profile?['total_revenue']?.toString() ?? '0') ?? 0;
    final sales    = int.tryParse(profile?['total_sales']?.toString()      ?? '0') ?? 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // Résumé revenus
        Row(children: [
          _RevCard('\$${balance.toStringAsFixed(2)}',  'Disponible',      ZovaColors.primary),
          const SizedBox(width: 10),
          _RevCard('\$${revenue.toStringAsFixed(2)}',  'Total gagné',     ZovaColors.success),
          const SizedBox(width: 10),
          _RevCard('$sales',                            'Ventes',          ZovaColors.accent),
        ]),

        const SizedBox(height: 24),

        // Sources de revenus
        const Text('Sources de revenus', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        _RevenueSource('🛍️', 'Ventes produits',   '\$0.00',  0.0,  ZovaColors.primary),
        _RevenueSource('🎁', 'Cadeaux live',       '\$0.00',  0.0,  ZovaColors.gold),
        _RevenueSource('👥', 'Programme créateur', '\$0.00',  0.0,  ZovaColors.accent),
        _RevenueSource('📢', 'Sponsoring',         '\$0.00',  0.0,  ZovaColors.secondary),

        const SizedBox(height: 24),

        // Historique transactions
        const Text('Historique', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF1e1e2e))),
          child: Column(children: [
            const Text('📭', style: TextStyle(fontSize: 40)),
            const SizedBox(height: 12),
            const Text('Aucune transaction', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('Tes revenus apparaîtront ici', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12)),
          ]),
        ),

        const SizedBox(height: 24),

        // Programme créateur
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [ZovaColors.primary.withOpacity(0.2), ZovaColors.secondary.withOpacity(0.1)]),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ZovaColors.primary.withOpacity(0.3)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Text('💎', style: TextStyle(fontSize: 24)),
              SizedBox(width: 10),
              Text('Programme Créateur Pro', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 8),
            Text('Monétise tes vidéos, vends tes produits et reçois des cadeaux live',
              style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13, height: 1.4)),
            const SizedBox(height: 14),
            Row(children: [
              _ProFeature('✅ Monétisation vidéo'),
              const SizedBox(width: 12),
              _ProFeature('✅ Boutique intégrée'),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              _ProFeature('✅ Cadeaux live'),
              const SizedBox(width: 12),
              _ProFeature('✅ Analytics avancés'),
            ]),
          ]),
        ),

        const SizedBox(height: 40),
      ]),
    );
  }
}

class _RevCard extends StatelessWidget {
  final String value, label; final Color color;
  const _RevCard(this.value, this.label, this.color);
  @override
  Widget build(BuildContext context) => Expanded(child: Container(
    padding: const EdgeInsets.symmetric(vertical: 14),
    decoration: BoxDecoration(
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: color.withOpacity(0.2)),
    ),
    child: Column(children: [
      Text(value, style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w800, fontFamily: 'Syne'), textAlign: TextAlign.center),
      const SizedBox(height: 3),
      Text(label, style: TextStyle(color: ZovaColors.text3Dark, fontSize: 10), textAlign: TextAlign.center),
    ]),
  ));
}

class _RevenueSource extends StatelessWidget {
  final String emoji, label, amount; final double pct; final Color color;
  const _RevenueSource(this.emoji, this.label, this.amount, this.pct, this.color);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 10),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 13)),
        const Spacer(),
        Text(amount, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 6),
      ClipRRect(borderRadius: BorderRadius.circular(3),
        child: LinearProgressIndicator(value: pct, minHeight: 4, backgroundColor: const Color(0xFF1e1e2e),
          valueColor: AlwaysStoppedAnimation(color))),
    ]),
  );
}

class _ProFeature extends StatelessWidget {
  final String text;
  const _ProFeature(this.text);
  @override
  Widget build(BuildContext context) => Text(text, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 11));
}

// ── Tab Bar Delegate ──────────────────────────────────────────
class _TabDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  const _TabDelegate(this.tabBar);
  @override double get minExtent => tabBar.preferredSize.height;
  @override double get maxExtent => tabBar.preferredSize.height;
  @override bool shouldRebuild(_) => false;
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) =>
    Container(color: const Color(0xFF06060E), child: tabBar);
}
