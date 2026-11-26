import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

final _tontinesProvider = FutureProvider.autoDispose<List<dynamic>>((ref) async {
  return ref.read(zovaApiProvider).getGroupOrders();
});

class TontineScreen extends ConsumerWidget {
  const TontineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_tontinesProvider);
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF00D4AA),
        onPressed: () async {
          final created = await showModalBottomSheet<bool>(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => const _CreateTontineSheet(),
          );
          if (created == true) ref.invalidate(_tontinesProvider);
        },
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
      body: SafeArea(child: Column(children: [
        // Header
        Padding(padding: const EdgeInsets.fromLTRB(16,12,16,16), child: Row(children: [
          GestureDetector(onTap: () => Navigator.pop(context),
            child: Container(width:40,height:40,
              decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1e1e2e))),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18))),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ShaderMask(shaderCallback: (b) => const LinearGradient(colors: [Color(0xFF00F0FF), Color(0xFF00D4AA)]).createShader(b),
              child: const Text('Tontines & Paiement 4x 🤝', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800, fontFamily: 'Syne'))),
            Text('Épargne collective & Achats échelonnés sans frais', style: GoogleFonts.dmSans(color: ZovaColors.text3Dark, fontSize: 11)),
          ])),
        ])),

        // 22nd Century Split-Pay & Escrow Interactive Banner
        Padding(padding: const EdgeInsets.fromLTRB(16,0,16,16), child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF002820), Color(0xFF07141E)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF00D4AA).withOpacity(0.4)),
            boxShadow: [
              BoxShadow(color: const Color(0xFF00D4AA).withOpacity(0.12), blurRadius: 16, offset: const Offset(0, 4)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00D4AA).withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.bolt_rounded, color: Color(0xFF00D4AA), size: 20),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Payer en 4x Sans Frais (0% Intérêt)', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)),
                      Text('Financez vos achats groupés avec la protection Séquestre', style: TextStyle(color: Color(0xFF00E5A0), fontSize: 11)),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black38,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white10),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('1ère mensualité : 25%', style: TextStyle(color: Colors.white70, fontSize: 11)),
                    Text('•', style: TextStyle(color: Colors.white38)),
                    Text('Livraison garantie', style: TextStyle(color: Colors.white70, fontSize: 11)),
                    Text('•', style: TextStyle(color: Colors.white38)),
                    Text('Zéro frais bancaires', style: TextStyle(color: Color(0xFF00D4AA), fontSize: 11, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
        )),

        Expanded(child: async.when(
          loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF00D4AA), strokeWidth: 2)),
          error: (_, __) => const Center(child: Text('Erreur', style: TextStyle(color: Colors.white))),
          data: (tontines) => tontines.isEmpty
            ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Text('🤝', style: TextStyle(fontSize: 64)),
                const SizedBox(height: 16),
                const Text('Aucune tontine active', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text('Crée la première tontine !', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 13)),
              ]))
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16,0,16,24),
                itemCount: tontines.length,
                itemBuilder: (_, i) => _TontineCard(
                  tontine: tontines[i] as Map<String,dynamic>,
                  onTap: () => context.push('/tontine/${tontines[i]['id']}'),
                ),
              ),
        )),
      ])),
    );
  }
}

class _TontineCard extends StatefulWidget {
  final Map<String,dynamic> tontine;
  final VoidCallback onTap;
  const _TontineCard({required this.tontine, required this.onTap});
  @override State<_TontineCard> createState() => _TontineCardState();
}

class _TontineCardState extends State<_TontineCard> {
  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _calc();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) { if (mounted) setState(_calc); });
  }
  @override void dispose() { _timer?.cancel(); super.dispose(); }

  void _calc() {
    try {
      final end = DateTime.parse(widget.tontine['expires_at'] as String).toLocal();
      final diff = end.difference(DateTime.now());
      _remaining = diff.isNegative ? Duration.zero : diff;
    } catch (_) { _remaining = Duration.zero; }
  }

  String _pad(int n) => n.toString().padLeft(2,'0');

  @override
  Widget build(BuildContext context) {
    final t = widget.tontine;
    final title        = t['product_title']      as String? ?? t['title'] as String? ?? '';
    final organizer    = t['organizer_username']  as String? ?? '';
    final current      = int.tryParse(t['current_members']?.toString() ?? '0') ?? 0;
    final target       = int.tryParse(t['target_members']?.toString()  ?? '1') ?? 1;
    final amtPerMember = double.tryParse(t['amount_per_member']?.toString() ?? '0') ?? 0;
    final collected    = double.tryParse(t['amount_collected']?.toString() ?? '0') ?? 0;
    final total        = double.tryParse(t['total_amount']?.toString()    ?? '0') ?? 0;
    final progress     = target > 0 ? current / target : 0.0;
    final images       = t['product_images'];
    String? img;
    if (images is List && images.isNotEmpty) img = images[0] as String?;
    final h = _remaining.inHours;
    final m = _remaining.inMinutes % 60;
    final s = _remaining.inSeconds % 60;
    final isUrgent = _remaining.inHours < 6;
    final spotsLeft = target - current;

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(18), border: Border.all(color: isUrgent ? const Color(0xFF00D4AA40) : const Color(0xFF1e1e2e))),
        child: Column(children: [
          // Image + overlay
          ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            child: Stack(children: [
              SizedBox(height: 140, width: double.infinity,
                child: img != null
                  ? Image.network(img, fit: BoxFit.cover, errorBuilder: (_,__,___) => Container(color: const Color(0xFF131320), child: const Center(child: Text('🛍️', style: TextStyle(fontSize: 40)))))
                  : Container(color: const Color(0xFF131320), child: const Center(child: Text('🛍️', style: TextStyle(fontSize: 40))))),
              const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.transparent, Color(0xCC000000)], begin: Alignment.topCenter, end: Alignment.bottomCenter))),
              // Timer
              Positioned(top: 10, right: 10, child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20), border: Border.all(color: isUrgent ? const Color(0xFF00D4AA60) : Colors.white12)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.timer_outlined, color: Color(0xFF00D4AA), size: 12),
                  const SizedBox(width: 4),
                  Text('${_pad(h)}:${_pad(m)}:${_pad(s)}', style: const TextStyle(color: Color(0xFF00D4AA), fontSize: 11, fontWeight: FontWeight.w700, fontFamily: 'Syne')),
                ]),
              )),
              // Spots
              Positioned(top: 10, left: 10, child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: spotsLeft <= 1 ? const Color(0xFFFF6B6B20) : Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: spotsLeft <= 1 ? const Color(0xFFFF6B6B60) : Colors.white12),
                ),
                child: Text('$spotsLeft place${spotsLeft > 1 ? 's' : ''} restante${spotsLeft > 1 ? 's' : ''}',
                  style: TextStyle(color: spotsLeft <= 1 ? const Color(0xFFFF6B6B) : Colors.white70, fontSize: 11, fontWeight: FontWeight.w600)),
              )),
            ]),
          ),

          Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700), maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.person_outline_rounded, color: ZovaColors.primary, size: 13),
              const SizedBox(width: 4),
              Text('Organisé par @$organizer', style: GoogleFonts.dmSans(color: ZovaColors.text3Dark, fontSize: 11)),
            ]),
            const SizedBox(height: 12),

            // Membres avatars
            Row(children: [
              ...List.generate(target, (i) => Container(
                width: 32, height: 32, margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                  gradient: i < current ? const LinearGradient(colors: [Color(0xFF00D4AA), Color(0xFF00A878)]) : null,
                  color: i < current ? null : const Color(0xFF1e1e2e),
                  shape: BoxShape.circle,
                  border: Border.all(color: i < current ? Colors.transparent : const Color(0xFF2e2e3e)),
                ),
                child: Center(child: i < current
                  ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
                  : const Icon(Icons.person_outline_rounded, color: ZovaColors.text3Dark, size: 16)),
              )),
              const Spacer(),
              Text('$current/$target membres', style: const TextStyle(color: Color(0xFF00D4AA), fontSize: 12, fontWeight: FontWeight.w700)),
            ]),

            const SizedBox(height: 10),

            // Progress bar
            ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(
              value: progress, minHeight: 8,
              backgroundColor: const Color(0xFF1e1e2e),
              valueColor: const AlwaysStoppedAnimation(Color(0xFF00D4AA)),
            )),

            const SizedBox(height: 10),

            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Ta part', style: GoogleFonts.dmSans(color: ZovaColors.text3Dark, fontSize: 10)),
                Text('${amtPerMember.toStringAsFixed(0)} FCFA', style: const TextStyle(color: Color(0xFF00D4AA), fontSize: 16, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
              ]),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('Total produit', style: GoogleFonts.dmSans(color: ZovaColors.text3Dark, fontSize: 10)),
                Text('${total.toStringAsFixed(0)} FCFA', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
            ]),

            const SizedBox(height: 12),

            GestureDetector(
              onTap: widget.onTap,
              child: Container(
                width: double.infinity, height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF00D4AA), Color(0xFF00A878)]),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [BoxShadow(color: const Color(0xFF00D4AA).withOpacity(0.3), blurRadius: 12, offset: const Offset(0,4))],
                ),
                child: const Center(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('🤝', style: TextStyle(fontSize: 16)),
                  SizedBox(width: 8),
                  Text('Rejoindre la tontine', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                ])),
              ),
            ),
          ])),
        ]),
      ),
    );
  }
}

class _CreateTontineSheet extends ConsumerStatefulWidget {
  const _CreateTontineSheet();
  @override
  ConsumerState<_CreateTontineSheet> createState() => _CreateTontineSheetState();
}

class _CreateTontineSheetState extends ConsumerState<_CreateTontineSheet> {
  List<dynamic> _products = [];
  String? _selectedProductId;
  int _targetMembers = 3;
  int _durationHours = 48;
  bool _loadingProducts = true;
  bool _creating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    try {
      final api = ref.read(zovaApiProvider);
      final res = await api.getMyProducts();
      final data = (res['data'] as List?) ?? [];
      if (mounted) setState(() { _products = data; _loadingProducts = false; });
    } catch (_) {
      if (mounted) setState(() => _loadingProducts = false);
    }
  }

  Future<void> _create() async {
    if (_selectedProductId == null) { setState(() => _error = 'Choisis un produit'); return; }
    setState(() { _creating = true; _error = null; });
    try {
      final api = ref.read(zovaApiProvider);
      await api.createGroupOrder(productId: _selectedProductId!, targetMembers: _targetMembers, durationHours: _durationHours);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() {
        _error = 'Impossible de créer la tontine. Vérifie que tu as bien sélectionné un produit.';
        _creating = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(color: Color(0xFF0E0E18), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFF1e1e2e), borderRadius: BorderRadius.circular(2))),
      const SizedBox(height: 20),
      const Text('Créer une tontine', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700, fontFamily: 'Syne')),
      const SizedBox(height: 16),

      const Align(alignment: Alignment.centerLeft, child: Text('Produit', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
      const SizedBox(height: 8),
      _loadingProducts
        ? const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Center(child: CircularProgressIndicator(color: Color(0xFF00D4AA), strokeWidth: 2)))
        : _products.isEmpty
          ? Text('Tu dois avoir au moins un produit dans ta boutique pour créer une tontine.', style: TextStyle(color: Colors.grey[400], fontSize: 12))
          : Container(
              decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1e1e2e))),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: DropdownButtonHideUnderline(child: DropdownButton<String>(
                value: _selectedProductId,
                isExpanded: true,
                dropdownColor: const Color(0xFF131320),
                hint: const Text('Choisis un produit', style: TextStyle(color: Colors.grey)),
                style: const TextStyle(color: Colors.white),
                items: _products.map((p) {
                  final prod = p as Map<String, dynamic>;
                  return DropdownMenuItem<String>(value: prod['id'] as String, child: Text(prod['title']?.toString() ?? ''));
                }).toList(),
                onChanged: (val) => setState(() => _selectedProductId = val),
              )),
            ),

      const SizedBox(height: 16),
      const Align(alignment: Alignment.centerLeft, child: Text('Nombre de membres cible', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
      const SizedBox(height: 8),
      Row(children: [
        IconButton(onPressed: () => setState(() => _targetMembers = (_targetMembers - 1).clamp(2, 20)), tooltip: 'Réduire le nombre de membres', icon: const Icon(Icons.remove_circle_outline, color: Colors.white)),
        Text('$_targetMembers', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
        IconButton(onPressed: () => setState(() => _targetMembers = (_targetMembers + 1).clamp(2, 20)), tooltip: 'Augmenter le nombre de membres', icon: const Icon(Icons.add_circle_outline, color: Colors.white)),
      ]),

      const SizedBox(height: 8),
      const Align(alignment: Alignment.centerLeft, child: Text('Durée', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [24, 48, 72].map((h) {
        final selected = _durationHours == h;
        return ChoiceChip(
          label: Text('${h}h'),
          selected: selected,
          onSelected: (_) => setState(() => _durationHours = h),
          selectedColor: const Color(0xFF00D4AA).withOpacity(0.2),
          labelStyle: TextStyle(color: selected ? const Color(0xFF00D4AA) : Colors.grey),
          backgroundColor: const Color(0xFF131320),
        );
      }).toList()),

      if (_error != null) ...[
        const SizedBox(height: 12),
        Text(_error!, style: const TextStyle(color: ZovaColors.error, fontSize: 12)),
      ],

      const SizedBox(height: 20),
      GestureDetector(
        onTap: _creating ? null : _create,
        child: Container(width: double.infinity, height: 50,
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF00D4AA), Color(0xFF00A878)]), borderRadius: BorderRadius.circular(14)),
          child: Center(child: _creating
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : const Text('Créer la tontine', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)))),
      ),
    ]),
  );
}
