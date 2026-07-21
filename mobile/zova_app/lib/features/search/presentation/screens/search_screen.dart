import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> with SingleTickerProviderStateMixin {
  final _ctrl  = TextEditingController();
  final _focus = FocusNode();
  late TabController _tabs;
  String _query = ''; bool _loading = false;
  List<dynamic> _videos = [], _users = [], _products = [];
  final _trending = ['#fashion','#tech','#food','#sport','#music','#art','#lifestyle','#comedy','#travel','#gaming'];
  final _recent = <String>[];

  @override
  void initState() { super.initState(); _tabs = TabController(length: 3, vsync: this); _focus.requestFocus(); }
  @override
  void dispose() { _ctrl.dispose(); _focus.dispose(); _tabs.dispose(); super.dispose(); }

  Future<void> _search(String q) async {
    if (q.trim().isEmpty) { setState(() { _query=''; _videos=[]; _users=[]; _products=[]; }); return; }
    setState(() { _query=q; _loading=true; });
    if (!_recent.contains(q)) { _recent.insert(0,q); if (_recent.length>8) _recent.removeLast(); }
    try {
      final api = ref.read(zovaApiProvider);
      final results = await Future.wait([
        api.exploreVideos(search: q).catchError((_) => <dynamic>[]),
        api.searchUsers(q).catchError((_) => <dynamic>[]),
        api.searchProducts(query: q).catchError((_) => <dynamic>[]),
      ]);
      if (mounted) setState(() { _videos=results[0] as List; _users=results[1] as List; _products=results[2] as List; _loading=false; });
    } catch (_) { if (mounted) setState(() => _loading=false); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16,12,16,12), child: Row(children: [
          GestureDetector(onTap: () => Navigator.pop(context),
            child: Container(width:40, height:40,
              decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1e1e2e))),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18))),
          const SizedBox(width: 10),
          Expanded(child: Container(height: 46,
            decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(14),
              border: Border.all(color: ZovaColors.primary.withOpacity(0.4))),
            child: Row(children: [
              const SizedBox(width: 12),
              const Icon(Icons.search_rounded, color: ZovaColors.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(child: TextField(
                controller: _ctrl, focusNode: _focus, autofocus: true,
                style: const TextStyle(color: Colors.white, fontSize: 15),
                decoration: InputDecoration(hintText: 'Vidéos, créateurs, produits...', hintStyle: TextStyle(color: ZovaColors.text3Dark, fontSize: 14), border: InputBorder.none, contentPadding: EdgeInsets.zero),
                onChanged: (v) => setState(() => _query=v),
                onSubmitted: _search, textInputAction: TextInputAction.search,
              )),
              if (_ctrl.text.isNotEmpty) GestureDetector(
                onTap: () { _ctrl.clear(); setState(() { _query=''; _videos=[]; _users=[]; _products=[]; }); },
                child: Padding(padding: const EdgeInsets.all(10), child: Icon(Icons.close_rounded, color: ZovaColors.text3Dark, size: 18))),
            ]))),
        ])),
        Expanded(child: _query.isEmpty ? _buildDiscover() : _buildResults()),
      ])),
    );
  }

  Widget _buildDiscover() => SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    if (_recent.isNotEmpty) ...[
      Row(children: [
        const Text('Récents', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
        const Spacer(),
        GestureDetector(onTap: () => setState(() => _recent.clear()), child: Text('Effacer', style: TextStyle(color: ZovaColors.primary, fontSize: 13))),
      ]),
      const SizedBox(height: 12),
      ..._recent.map((r) => GestureDetector(onTap: () { _ctrl.text=r; _search(r); },
        child: Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(children: [
          Container(width:36, height:36, decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.history_rounded, color: ZovaColors.text2Dark, size: 18)),
          const SizedBox(width: 12),
          Expanded(child: Text(r, style: const TextStyle(color: Colors.white, fontSize: 14))),
          Icon(Icons.north_west_rounded, color: ZovaColors.text3Dark, size: 16),
        ])))),
      const SizedBox(height: 24),
    ],
    const Text('Tendances 🔥', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
    const SizedBox(height: 12),
    Wrap(spacing: 8, runSpacing: 8, children: _trending.map((tag) => GestureDetector(
      onTap: () { _ctrl.text=tag; _search(tag); },
      child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF1e1e2e))),
        child: Text(tag, style: const TextStyle(color: ZovaColors.primary, fontSize: 13, fontWeight: FontWeight.w500))))).toList()),
  ]));

  Widget _buildResults() {
    final total = _videos.length + _users.length + _products.length;
    return Column(children: [
      TabBar(controller: _tabs, indicatorColor: ZovaColors.primary, indicatorWeight: 2,
        labelColor: Colors.white, unselectedLabelColor: ZovaColors.text3Dark,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        dividerColor: const Color(0xFF1e1e2e),
        tabs: [Tab(text: 'Vidéos (${_videos.length})'), Tab(text: 'Créateurs (${_users.length})'), Tab(text: 'Produits (${_products.length})')]),
      if (_loading) const Expanded(child: Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2)))
      else if (total==0) Expanded(child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('🔍', style: TextStyle(fontSize: 56)),
        const SizedBox(height: 16),
        Text('Aucun résultat pour "$_query"', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
      ])))
      else Expanded(child: TabBarView(controller: _tabs, children: [
        _VideosTab(videos: _videos), _UsersTab(users: _users), _ProductsTab(products: _products),
      ])),
    ]);
  }
}

class _VideosTab extends StatelessWidget {
  final List<dynamic> videos;
  const _VideosTab({required this.videos});
  String _fmt(int n) => n>=1000 ? '${(n/1000).toStringAsFixed(1)}K' : '$n';
  @override
  Widget build(BuildContext context) {
    if (videos.isEmpty) return Center(child: Text('Aucune vidéo', style: TextStyle(color: ZovaColors.text2Dark)));
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 0.75),
      itemCount: videos.length,
      itemBuilder: (_, i) {
        final v=videos[i] as Map<String,dynamic>;
        final thumb=v['thumbnail_url'] as String?;
        final title=v['title'] as String? ?? '';
        final views=int.tryParse(v['views_count']?.toString() ?? '0') ?? 0;
        return ClipRRect(borderRadius: BorderRadius.circular(12), child: Stack(fit: StackFit.expand, children: [
          thumb!=null ? Image.network(thumb, fit: BoxFit.cover, errorBuilder: (_,__,___) => Container(color: const Color(0xFF131320))) : Container(color: const Color(0xFF131320)),
          const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.transparent, Color(0xCC000000)], begin: Alignment.topCenter, end: Alignment.bottomCenter))),
          Positioned(bottom: 8, left: 8, right: 8, child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis)),
          Positioned(top: 8, right: 8, child: Container(padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2), decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(5)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 10), Text(_fmt(views), style: const TextStyle(color: Colors.white, fontSize: 9))]))),
        ]));
      },
    );
  }
}

class _UsersTab extends StatelessWidget {
  final List<dynamic> users;
  const _UsersTab({required this.users});
  String _fmt(int n) => n>=1000 ? '${(n/1000).toStringAsFixed(1)}K' : '$n';
  @override
  Widget build(BuildContext context) {
    if (users.isEmpty) return Center(child: Text('Aucun créateur', style: TextStyle(color: ZovaColors.text2Dark)));
    return ListView.builder(padding: const EdgeInsets.all(12), itemCount: users.length, itemBuilder: (_, i) {
      final u=users[i] as Map<String,dynamic>;
      final username=u['username'] as String? ?? '';
      final bio=u['bio'] as String? ?? '';
      final followers=int.tryParse(u['followers_count']?.toString() ?? '0') ?? 0;
      final verified=u['is_verified'] as bool? ?? false;
      return Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
        child: Row(children: [
          Container(width:50, height:50, decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
            child: Center(child: Text(username.isNotEmpty ? username[0].toUpperCase() : '?', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'Syne')))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Text('@$username', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
              if (verified) ...[const SizedBox(width: 4), const Icon(Icons.verified_rounded, color: ZovaColors.primary, size: 14)]]),
            if (bio.isNotEmpty) Text(bio, style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
            Text('${_fmt(followers)} abonnés', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 11)),
          ])),
          Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(20)),
            child: const Text('Suivre', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600))),
        ]));
    });
  }
}

class _ProductsTab extends StatelessWidget {
  final List<dynamic> products;
  const _ProductsTab({required this.products});
  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return Center(child: Text('Aucun produit', style: TextStyle(color: ZovaColors.text2Dark)));
    return GridView.builder(padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 0.8),
      itemCount: products.length,
      itemBuilder: (_, i) {
        final p=products[i] as Map<String,dynamic>;
        final title=p['title'] as String? ?? '';
        final price=double.tryParse(p['base_price']?.toString() ?? '0') ?? 0;
        final image=(p['images'] as List?)?.isNotEmpty==true ? p['images'][0] as String? : null;
        return GestureDetector(onTap: () => context.push('/product/${p['id']}'),
          child: Container(decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                child: image!=null ? Image.network(image, fit: BoxFit.cover, width: double.infinity, errorBuilder: (_,__,___) => Container(color: const Color(0xFF131320), child: const Center(child: Text('🛍️', style: TextStyle(fontSize: 32))))) : Container(color: const Color(0xFF131320), child: const Center(child: Text('🛍️', style: TextStyle(fontSize: 32)))))),
              Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                ShaderMask(shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
                  child: Text('\$${price.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800))),
              ])),
            ])));
      });
  }
}
