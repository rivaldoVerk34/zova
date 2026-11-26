import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';
import '../../../../core/providers/auth_provider.dart';

const _agoraAppId = '9611a4fb84c14bad94c987c757f9217c';

final _livesProvider = FutureProvider<List<Map<String,dynamic>>>((ref) async {
  try {
    final res = await ref.read(zovaApiProvider).getLives();
    return res.cast<Map<String,dynamic>>();
  } catch (_) { return []; }
});

class LiveScreen extends ConsumerStatefulWidget {
  const LiveScreen({super.key});
  @override ConsumerState<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends ConsumerState<LiveScreen> with TickerProviderStateMixin {
  late AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
  }

  @override
  void dispose() { _pulseCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final livesAsync = ref.watch(_livesProvider);
    return Scaffold(
      backgroundColor: ZovaColors.bg1,
      body: SafeArea(child: Column(children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(children: [
            ShaderMask(
              shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
              child: const Text('Lives', style: TextStyle(color: Colors.white, fontSize: 26,
                fontWeight: FontWeight.w800, fontFamily: 'Syne', letterSpacing: -1)),
            ),
            const SizedBox(width: 10),
            AnimatedBuilder(animation: _pulseCtrl, builder: (_, __) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: ZovaColors.secondary.withOpacity(0.15 + _pulseCtrl.value * 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: ZovaColors.secondary.withOpacity(0.4)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 6, height: 6, decoration: const BoxDecoration(color: ZovaColors.secondary, shape: BoxShape.circle)),
                const SizedBox(width: 5),
                Text('EN DIRECT', style: GoogleFonts.dmSans(color: ZovaColors.secondary, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1)),
              ]),
            )),
            const Spacer(),
            if (!kIsWeb) GestureDetector(
              onTap: _showStartSheet,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(20)),
                child: const Row(children: [
                  Icon(Icons.videocam_rounded, color: Colors.white, size: 16),
                  SizedBox(width: 6),
                  Text('Démarrer', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
          ]),
        ),

        // Lives list
        Expanded(child: livesAsync.when(
          loading: () => _shimmer(),
          error:   (_, __) => _empty(),
          data:    (lives) => lives.isEmpty ? _empty() : _buildList(lives),
        )),
      ])),
    );
  }

  Widget _buildList(List<Map<String,dynamic>> lives) => ListView.builder(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
    itemCount: lives.length,
    itemBuilder: (_, i) => _LiveCard(
      live: lives[i],
      onTap: () => _joinLive(lives[i]),
    ),
  );

  Widget _shimmer() => ListView.builder(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
    itemCount: 3,
    itemBuilder: (_, i) => _ShimmerCard(delay: Duration(milliseconds: i * 100)),
  );

  Widget _empty() => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    const _SignalPulse(),
    const SizedBox(height: 28),
    const Text('Aucun live en cours',
      style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
    const SizedBox(height: 8),
    Text('Sois le premier à démarrer !', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 14)),
    if (!kIsWeb) ...[
      const SizedBox(height: 8),
      GestureDetector(
        onTap: _showStartSheet,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
          decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(24)),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.videocam_rounded, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Text('Démarrer un live 🔴', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    ],
  ]));

  void _joinLive(Map<String,dynamic> live) {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Le live est disponible sur mobile uniquement'),
        backgroundColor: ZovaColors.primary,
      ));
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => _LiveViewScreen(live: live)));
  }

  void _showStartSheet() {
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
      builder: (_) => _StartSheet(onStart: (title, category) {
        Navigator.pop(context);
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => _BroadcastScreen(title: title, category: category),
        ));
      }),
    );
  }
}

// ── Live Card Premium ─────────────────────────────────────────
class _LiveCard extends StatefulWidget {
  final Map<String,dynamic> live;
  final VoidCallback onTap;
  const _LiveCard({required this.live, required this.onTap});
  @override State<_LiveCard> createState() => _LiveCardState();
}

class _LiveCardState extends State<_LiveCard> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _ctrl  = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
    _pulse = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  String _fmt(int n) => n >= 1000 ? '${(n/1000).toStringAsFixed(1)}K' : '$n';

  @override
  Widget build(BuildContext context) {
    final live     = widget.live;
    final creator  = live['creator']        as String? ?? 'creator';
    final title    = live['title']          as String? ?? '';
    final viewers  = int.tryParse(live['viewer_count']?.toString() ?? '0') ?? 0;
    final category = live['category']       as String? ?? '';
    final thumb    = live['thumbnail_url']  as String?;
    final verified = live['verified']       as bool?   ?? false;

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        height: 220,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(fit: StackFit.expand, children: [
            // Background
            thumb != null && thumb.isNotEmpty
              ? Image.network(thumb, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _bg())
              : _bg(),

            // Gradient overlay
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
              colors: [Color(0x44000000), Colors.transparent, Color(0xDD000000)],
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              stops: [0, 0.4, 1],
            ))),

            // Top badges
            Positioned(top: 12, left: 12, right: 12, child: Row(children: [
              // LIVE badge pulsant
              AnimatedBuilder(animation: _pulse, builder: (_, __) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  gradient: ZovaColors.gradientPrimary,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.4 + _pulse.value * 0.2), blurRadius: 12)],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 6, height: 6, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                  const SizedBox(width: 5),
                  Text('LIVE', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1)),
                ]),
              )),
              const SizedBox(width: 8),
              // Viewers
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                child: Row(children: [
                  const Icon(Icons.remove_red_eye_outlined, color: Colors.white70, size: 13),
                  const SizedBox(width: 4),
                  Text(_fmt(viewers), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                ]),
              ),
              const Spacer(),
              // Catégorie
              if (category.isNotEmpty) Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: ZovaColors.primary.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: ZovaColors.primary.withOpacity(0.4)),
                ),
                child: Text(category, style: const TextStyle(color: ZovaColors.primary, fontSize: 11, fontWeight: FontWeight.w600)),
              ),
            ])),

            // Bottom info
            Positioned(bottom: 14, left: 14, right: 14, child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              if (title.isNotEmpty) Text(title,
                style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700, height: 1.3,
                  shadows: [Shadow(color: Colors.black87, blurRadius: 8)]),
                maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 10),
              Row(children: [
                Container(width: 36, height: 36,
                  decoration: BoxDecoration(
                    gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.4), blurRadius: 8)],
                  ),
                  child: Center(child: Text(
                    creator.isNotEmpty ? creator[0].toUpperCase() : '?',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15, fontFamily: 'Syne')))),
                const SizedBox(width: 10),
                Expanded(child: Row(children: [
                  Text('@$creator', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700,
                    shadows: [Shadow(color: Colors.black87, blurRadius: 4)])),
                  if (verified) ...[const SizedBox(width: 4), const Icon(Icons.verified_rounded, color: ZovaColors.primary, size: 14)],
                ])),
                // Bouton rejoindre
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.4), blurRadius: 12)]),
                  child: const Text('Rejoindre', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ]),
            ])),
          ]),
        ),
      ),
    );
  }

  Widget _bg() {
    final grads = [
      [const Color(0xFF1a0533), const Color(0xFF0d1a2e)],
      [const Color(0xFF0d2a1a), const Color(0xFF1a1a0d)],
      [const Color(0xFF2a0d1a), const Color(0xFF1a0533)],
    ];
    final hash = (widget.live['id'] as String? ?? '').hashCode.abs();
    return Container(decoration: BoxDecoration(
      gradient: LinearGradient(colors: grads[hash % grads.length], begin: Alignment.topLeft, end: Alignment.bottomRight)),
      child: const Center(child: Icon(Icons.live_tv_rounded, color: Colors.white24, size: 80)));
  }
}

// ── Shimmer Card ──────────────────────────────────────────────
class _ShimmerCard extends StatefulWidget {
  final Duration delay;
  const _ShimmerCard({required this.delay});
  @override State<_ShimmerCard> createState() => _ShimmerCardState();
}

class _ShimmerCardState extends State<_ShimmerCard> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
  }
  @override void dispose() { _ctrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _ctrl,
    builder: (_, __) => Container(
      margin: const EdgeInsets.only(bottom: 14),
      height: 220,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(colors: [
          const Color(0xFF131320),
          Color.lerp(const Color(0xFF131320), const Color(0xFF1e1e35), _ctrl.value)!,
          const Color(0xFF131320),
        ], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
    ),
  );
}

// ── Broadcast Screen (streamer) ───────────────────────────────
class _BroadcastScreen extends ConsumerStatefulWidget {
  final String title, category;
  const _BroadcastScreen({required this.title, required this.category});
  @override ConsumerState<_BroadcastScreen> createState() => _BroadcastScreenState();
}

class _BroadcastScreenState extends ConsumerState<_BroadcastScreen> {
  RtcEngine? _engine;
  final _chatCtrl = TextEditingController();
  final List<_Msg> _messages = [];
  bool _muted = false, _camOff = false, _loading = true;
  int _viewers = 0, _secs = 0;
  String? _liveId, _error;
  Timer? _battlePoller;
  Map<String, dynamic>? _activeBattle;

  @override
  void initState() { super.initState(); _init(); }

  Future<void> _init() async {
    try {
      final user = ref.read(authStateProvider);
      if (user == null) { setState(() { _error = 'Non connecté'; _loading = false; }); return; }
      final api = ref.read(zovaApiProvider);
      final live = await api.startLive(title: widget.title, category: widget.category);
      _liveId = live['id'] as String?;
      final channel = live['stream_key'] as String? ?? _liveId ?? 'zova_${user.id}';
      final tokenData = await api.getAgoraToken(channel: channel, role: 'publisher');
      final token = tokenData['token'] as String;

      _engine = createAgoraRtcEngine();
      await _engine!.initialize(RtcEngineContext(appId: _agoraAppId));
      await _engine!.enableVideo();
      await _engine!.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
      _engine!.registerEventHandler(RtcEngineEventHandler(
        onUserJoined:  (_, __, ___) => setState(() => _viewers++),
        onUserOffline: (_, __, ___) => setState(() { if (_viewers > 0) _viewers--; }),
      ));
      await _engine!.startPreview();
      await _engine!.joinChannel(token: token, channelId: channel, uid: 0,
        options: const ChannelMediaOptions(
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          channelProfile: ChannelProfileType.channelProfileLiveBroadcasting));
      setState(() => _loading = false);
      _startBattlePolling();
      Stream.periodic(const Duration(seconds: 1)).listen((_) { if (mounted) setState(() => _secs++); });
    } catch (e) { setState(() { _error = e.toString(); _loading = false; }); }
  }

  void _startBattlePolling() {
    _battlePoller?.cancel();
    _battlePoller = Timer.periodic(const Duration(seconds: 3), (_) async {
      if (_liveId == null) return;
      try {
        final battle = await ref.read(zovaApiProvider).getActiveBattle(_liveId!);
        if (mounted) setState(() => _activeBattle = battle);
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _battlePoller?.cancel();
    _engine?.leaveChannel();
    _engine?.release();
    _chatCtrl.dispose();
    super.dispose();
  }

  void _showStartBattleDialog() async {
    try {
      final lives = await ref.read(zovaApiProvider).getLives();
      final otherLives = lives.where((l) => l['id'] != _liveId).toList();

      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        backgroundColor: const Color(0xFF161626),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Défier un Créateur en PK Battle ⚔️', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    IconButton(icon: const Icon(Icons.close, color: Colors.white54), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                const SizedBox(height: 8),
                const Text('Partage des cadeaux 50/50 avec la plateforme. Le créateur avec le plus de points remporte le duel !', style: TextStyle(color: Colors.white60, fontSize: 12)),
                const SizedBox(height: 16),
                if (otherLives.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: Text('Aucun autre live en cours pour le moment.', style: TextStyle(color: Colors.white54))),
                  )
                else
                  ...otherLives.map((ol) => ListTile(
                    leading: const CircleAvatar(backgroundColor: Color(0xFFFF2D55), child: Icon(Icons.sports_kabaddi, color: Colors.white)),
                    title: Text('@${ol['creator'] ?? 'streamer'}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    subtitle: Text(ol['title'] ?? 'En direct', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    trailing: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF2D55)),
                      onPressed: () async {
                        Navigator.pop(ctx);
                        if (_liveId == null) return;
                        try {
                          await ref.read(zovaApiProvider).startLiveBattle(
                            hostStreamId: _liveId!,
                            challengerStreamId: ol['id'] as String,
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('PK Battle Lancé pour 5 minutes ! 🔥'), backgroundColor: Color(0xFFFF2D55)),
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.redAccent),
                          );
                        }
                      },
                      child: const Text('Défier'),
                    ),
                  )),
              ],
            ),
          ),
        ),
      );
    } catch (_) {}
  }

  String get _dur { final m = _secs ~/ 60; final s = _secs % 60; return '${m.toString().padLeft(2,'0')}:${s.toString().padLeft(2,'0')}'; }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(backgroundColor: Colors.black,
      body: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        CircularProgressIndicator(color: ZovaColors.primary),
        SizedBox(height: 16),
        Text('Démarrage du live...', style: TextStyle(color: Colors.white)),
      ])));

    if (_error != null) return Scaffold(backgroundColor: Colors.black,
      body: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('❌', style: TextStyle(fontSize: 48)),
        const SizedBox(height: 16),
        Text(_error!, style: const TextStyle(color: Colors.white), textAlign: TextAlign.center),
        const SizedBox(height: 24),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Retour', style: TextStyle(color: ZovaColors.primary))),
      ])));

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        // Camera preview
        if (_engine != null && !_camOff)
          AgoraVideoView(controller: VideoViewController(rtcEngine: _engine!, canvas: const VideoCanvas(uid: 0)))
        else Container(color: Colors.black, child: const Center(child: Icon(Icons.videocam_off_rounded, color: Colors.white24, size: 80))),

        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
          colors: [Color(0xCC000000), Colors.transparent, Colors.transparent, Color(0xEE000000)],
          begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0, 0.2, 0.5, 1])),
          child: SizedBox.expand()),

        // Header
        SafeArea(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(8)),
              child: Row(children: [
                Container(width: 6, height: 6, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Text('LIVE $_dur', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ]),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(8)),
              child: Row(children: [
                const Icon(Icons.remove_red_eye_outlined, color: Colors.white70, size: 13),
                const SizedBox(width: 4),
                Text('$_viewers', style: const TextStyle(color: Colors.white, fontSize: 12)),
              ]),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () async { if (_liveId != null) await ref.read(zovaApiProvider).endLive(_liveId!); if (mounted) Navigator.pop(context); },
              child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(20)),
                child: const Text('Terminer', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
            ),
          ]))),

        // PK Battle Bar Overlay
        if (_activeBattle != null && _activeBattle!['status'] == 'active')
          Positioned(
            top: 75,
            left: 16,
            right: 16,
            child: _PKBattleBar(battle: _activeBattle!),
          ),

        // Chat
        Positioned(bottom: 80, left: 16, right: 70,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
            children: _messages.reversed.take(5).toList().reversed.map((m) =>
              Padding(padding: const EdgeInsets.only(bottom: 6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(10)),
                  child: RichText(text: TextSpan(children: [
                    TextSpan(text: '@${m.user}: ', style: const TextStyle(color: ZovaColors.accent, fontSize: 12, fontWeight: FontWeight.w600)),
                    TextSpan(text: m.text, style: const TextStyle(color: Colors.white, fontSize: 13)),
                  ])),
                ))).toList())),

        // Actions
        Positioned(right: 12, bottom: 90, child: Column(children: [
          _Btn(
            icon: Icons.sports_kabaddi_rounded,
            color: const Color(0xFFFF2D55),
            onTap: _showStartBattleDialog,
          ),
          _Btn(icon: _muted ? Icons.mic_off_rounded : Icons.mic_rounded, color: _muted ? Colors.red : Colors.white,
            onTap: () async { await _engine?.muteLocalAudioStream(!_muted); setState(() => _muted = !_muted); }),
          _Btn(icon: _camOff ? Icons.videocam_off_rounded : Icons.videocam_rounded, color: _camOff ? Colors.red : Colors.white,
            onTap: () async { await _engine?.muteLocalVideoStream(!_camOff); setState(() => _camOff = !_camOff); }),
          _Btn(icon: Icons.flip_camera_ios_rounded, color: Colors.white, onTap: () => _engine?.switchCamera()),
        ])),

        // Input chat
        Positioned(bottom: 0, left: 0, right: 0,
          child: Container(
            padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).padding.bottom + 16),
            color: Colors.black87,
            child: Row(children: [
              Expanded(child: TextField(controller: _chatCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Écrire un message...', hintStyle: const TextStyle(color: Colors.white38),
                  filled: true, fillColor: Colors.black38,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
                onSubmitted: (_) => _send())),
              const SizedBox(width: 8),
              GestureDetector(onTap: _send, child: Container(width: 44, height: 44,
                decoration: const BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
                child: const Icon(Icons.send_rounded, color: Colors.white, size: 18))),
            ]))),
      ]),
    );
  }

  void _send() { if (_chatCtrl.text.trim().isEmpty) return; setState(() => _messages.add(_Msg('moi', _chatCtrl.text.trim()))); _chatCtrl.clear(); }
}

// ── Viewer Screen ─────────────────────────────────────────────
class _LiveViewScreen extends ConsumerStatefulWidget {
  final Map<String,dynamic> live;
  const _LiveViewScreen({required this.live});
  @override ConsumerState<_LiveViewScreen> createState() => _LiveViewScreenState();
}

class _LiveViewScreenState extends ConsumerState<_LiveViewScreen> {
  RtcEngine? _engine;
  int? _remoteUid;
  final _chatCtrl = TextEditingController();
  final List<_Msg> _messages = [];
  bool _loading = true;
  String? _error;
  Timer? _battlePoller;
  Map<String, dynamic>? _activeBattle;
  Map<String, dynamic>? _pinnedSuperChat;

  @override
  void initState() { super.initState(); _join(); }

  Future<void> _join() async {
    try {
      final channel = widget.live['stream_key'] as String? ?? widget.live['id'] as String;
      final tokenData = await ref.read(zovaApiProvider).getAgoraToken(channel: channel, role: 'subscriber');
      final token = tokenData['token'] as String;
      _engine = createAgoraRtcEngine();
      await _engine!.initialize(RtcEngineContext(appId: _agoraAppId));
      await _engine!.enableVideo();
      await _engine!.setClientRole(role: ClientRoleType.clientRoleAudience);
      _engine!.registerEventHandler(RtcEngineEventHandler(
        onUserJoined:  (_, uid, __) => setState(() => _remoteUid = uid),
        onUserOffline: (_, __, ___) => setState(() => _remoteUid = null),
      ));
      await _engine!.joinChannel(token: token, channelId: channel, uid: 0,
        options: const ChannelMediaOptions(
          clientRoleType: ClientRoleType.clientRoleAudience,
          channelProfile: ChannelProfileType.channelProfileLiveBroadcasting));
      await ref.read(zovaApiProvider).joinLive(widget.live['id'] as String);
      setState(() => _loading = false);
      _startBattlePolling();
    } catch (e) { setState(() { _error = e.toString(); _loading = false; }); }
  }

  void _startBattlePolling() {
    _battlePoller?.cancel();
    _pollLiveExtras();
    _battlePoller = Timer.periodic(const Duration(seconds: 3), (_) => _pollLiveExtras());
  }

  Future<void> _pollLiveExtras() async {
    final liveId = widget.live['id'] as String? ?? '';
    if (liveId.isEmpty) return;
    try {
      final api = ref.read(zovaApiProvider);
      final battle = await api.getActiveBattle(liveId);
      final scRes = await api.get('/live/$liveId/super-chat');
      final scList = (scRes.data['data'] as List?) ?? [];
      if (mounted) {
        setState(() {
          _activeBattle = battle;
          _pinnedSuperChat = scList.isNotEmpty
              ? Map<String, dynamic>.from(scList.first as Map)
              : null;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _battlePoller?.cancel();
    _engine?.leaveChannel();
    _engine?.release();
    _chatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(backgroundColor: Colors.black, body: Center(child: CircularProgressIndicator(color: ZovaColors.primary)));

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        // Video
        if (_remoteUid != null && _engine != null)
          AgoraVideoView(controller: VideoViewController.remote(
            rtcEngine: _engine!,
            canvas: VideoCanvas(uid: _remoteUid),
            connection: RtcConnection(channelId: widget.live['stream_key'] as String? ?? widget.live['id'] as String)))
        else Container(color: Colors.black87, child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Text('📡', style: TextStyle(fontSize: 64)),
          const SizedBox(height: 12),
          const Text('En attente du créateur...', style: TextStyle(color: Colors.white54)),
        ]))),

        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
          colors: [Color(0xCC000000), Colors.transparent, Colors.transparent, Color(0xEE000000)],
          begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0, 0.2, 0.5, 1])),
          child: SizedBox.expand()),

        // Header
        SafeArea(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(children: [
            Container(width: 36, height: 36, decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
              child: Center(child: Text((widget.live['creator'] as String? ?? 'Z')[0].toUpperCase(),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)))),
            const SizedBox(width: 8),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('@${widget.live['creator'] ?? ''}', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
              Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(4)),
                child: Text('LIVE', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700))),
            ]),
            const Spacer(),
            GestureDetector(onTap: () => Navigator.pop(context),
              child: Container(width: 36, height: 36, decoration: BoxDecoration(color: Colors.black45, shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded, color: Colors.white, size: 20))),
          ]))),

        // PK Battle Bar Overlay
        if (_activeBattle != null && _activeBattle!['status'] == 'active')
          Positioned(
            top: 75,
            left: 16,
            right: 16,
            child: _PKBattleBar(battle: _activeBattle!),
          ),

        // Chat + Super-Chat épinglé
        Positioned(bottom: 80, left: 16, right: 16,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_pinnedSuperChat != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFFFFD700).withOpacity(0.28),
                        const Color(0xFFFF8C00).withOpacity(0.22),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFFFD700).withOpacity(0.75), width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFFD700).withOpacity(0.25),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.auto_awesome, color: Color(0xFFFFD700), size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: RichText(
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: '@${_pinnedSuperChat!['username'] ?? 'Fan'}: ',
                                style: const TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.w800, fontSize: 12),
                              ),
                              TextSpan(
                                text: '${_pinnedSuperChat!['message'] ?? ''}',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD700),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '💛 ${_pinnedSuperChat!['coin_amount'] ?? 0}',
                          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ),
              ..._messages.reversed.take(5).toList().reversed.map((m) =>
                Padding(padding: const EdgeInsets.only(bottom: 6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(10)),
                    child: RichText(text: TextSpan(children: [
                      TextSpan(text: '@${m.user}: ', style: const TextStyle(color: ZovaColors.accent, fontSize: 12, fontWeight: FontWeight.w600)),
                      TextSpan(text: m.text, style: const TextStyle(color: Colors.white, fontSize: 13)),
                    ])),
                  ))),
            ])),

        // Gift animation overlay
        if (_giftAnim != null)
          Positioned.fill(
            child: IgnorePointer(
              child: _GiftOverlay(gift: _giftAnim!, onDone: () { if (mounted) setState(() => _giftAnim = null); }),
            ),
          ),

        Positioned(bottom: 0, left: 0, right: 0,
          child: Container(
            padding: EdgeInsets.fromLTRB(12, 10, 12, MediaQuery.of(context).padding.bottom + 12),
            color: Colors.black87,
            child: Row(children: [
              Expanded(child: TextField(controller: _chatCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Écrire un message...', hintStyle: const TextStyle(color: Colors.white38),
                  filled: true, fillColor: Colors.black38,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
                onSubmitted: (_) => _sendMsg())),
              const SizedBox(width: 6),
              // Super-Chat Button
              GestureDetector(
                onTap: () => _showSuperChatSheet(),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD700).withOpacity(0.18),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFFFD700), width: 1.2),
                  ),
                  child: const Center(child: Text('💛', style: TextStyle(fontSize: 18))),
                ),
              ),
              const SizedBox(width: 6),
              // Gift Button
              GestureDetector(
                onTap: () => _showGiftSheet(),
                child: Container(width: 44, height: 44,
                  decoration: BoxDecoration(
                    gradient: ZovaColors.gradientAccent,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: ZovaColors.accent.withOpacity(0.4), blurRadius: 10)],
                  ),
                  child: const Icon(Icons.card_giftcard_rounded, color: Colors.black, size: 20)),
              ),
              const SizedBox(width: 6),
              GestureDetector(onTap: _sendMsg, child: Container(width: 44, height: 44,
                decoration: const BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
                child: const Icon(Icons.send_rounded, color: Colors.white, size: 18))),
            ]))),
      ]),
    );
  }

  Map<String, dynamic>? _giftAnim;

  void _sendMsg() { if (_chatCtrl.text.trim().isEmpty) return; setState(() => _messages.add(_Msg('moi', _chatCtrl.text.trim()))); _chatCtrl.clear(); }

  void _showSuperChatSheet() {
    HapticFeedback.mediumImpact();
    final msgCtrl = TextEditingController();
    int selectedCoins = 50;
    bool sending = false;
    String? err;
    final liveId = widget.live['id'] as String? ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Color(0xFF1A0D2E),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '💛 Super-Chat Épinglé',
                  style: TextStyle(color: Color(0xFFFFD700), fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Mettez votre message en avant en haut du Live (70% pour le créateur)',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  children: [10, 50, 100, 500].map((amt) {
                    final active = selectedCoins == amt;
                    return ChoiceChip(
                      label: Text('💛 $amt', style: TextStyle(
                        color: active ? Colors.black : Colors.white,
                        fontWeight: FontWeight.w800,
                      )),
                      selected: active,
                      selectedColor: const Color(0xFFFFD700),
                      backgroundColor: Colors.white10,
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setModalState(() => selectedCoins = amt);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: msgCtrl,
                  maxLength: 150,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Votre message Super-Chat...',
                    hintStyle: const TextStyle(color: Colors.white38),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.06),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFFFD700)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: const Color(0xFFFFD700).withOpacity(0.4)),
                    ),
                  ),
                ),
                if (err != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(err!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
                  ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: sending
                        ? null
                        : () async {
                            final text = msgCtrl.text.trim();
                            if (text.isEmpty) {
                              setModalState(() => err = 'Écrivez un message.');
                              return;
                            }
                            setModalState(() {
                              sending = true;
                              err = null;
                            });
                            try {
                              await ref.read(zovaApiProvider).post(
                                '/live/$liveId/super-chat',
                                data: {'message': text, 'coinAmount': selectedCoins},
                              );
                              if (ctx.mounted) Navigator.pop(ctx);
                              _pollLiveExtras();
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    backgroundColor: Color(0xFFFFD700),
                                    content: Text('✅ Super-Chat envoyé !', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                                  ),
                                );
                              }
                            } catch (e) {
                              setModalState(() {
                                sending = false;
                                err = e.toString().replaceAll('Exception:', '').trim();
                              });
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD700),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: sending
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                        : Text('Envoyer Super-Chat ($selectedCoins Coins) ⚡', style: const TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showGiftSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _GiftSheet(
        liveId: widget.live['id'] as String? ?? '',
        api: ref.read(zovaApiProvider),
        onGiftSent: (gift) {
          Navigator.pop(context);
          setState(() => _giftAnim = gift);
        },
      ),
    );
  }
}

// ── Start Sheet ───────────────────────────────────────────────
class _StartSheet extends StatefulWidget {
  final void Function(String, String) onStart;
  const _StartSheet({required this.onStart});
  @override State<_StartSheet> createState() => _StartSheetState();
}

class _StartSheetState extends State<_StartSheet> {
  final _titleCtrl = TextEditingController();
  String _cat = 'Fashion';

  @override
  void dispose() { _titleCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final cats = ['Fashion', 'Tech', 'Beauty', 'Food', 'Sport', 'Music', 'Gaming', 'Art'];
    return Container(
      decoration: const BoxDecoration(color: ZovaColors.bg2, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4, decoration: BoxDecoration(color: ZovaColors.bg4, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 20),
        const Text('Démarrer un live', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
        const SizedBox(height: 20),
        TextField(controller: _titleCtrl, style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Titre de ton live...', hintStyle: TextStyle(color: ZovaColors.text3Dark),
            filled: true, fillColor: ZovaColors.bg3,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.bg4)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.bg4)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.primary)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14))),
        const SizedBox(height: 16),
        SizedBox(height: 40, child: ListView.separated(
          scrollDirection: Axis.horizontal, itemCount: cats.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final sel = cats[i] == _cat;
            return GestureDetector(
              onTap: () => setState(() => _cat = cats[i]),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  gradient: sel ? ZovaColors.gradientPrimary : null,
                  color: sel ? null : ZovaColors.bg3,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: sel ? Colors.transparent : ZovaColors.bg4)),
                child: Center(child: Text(cats[i], style: TextStyle(
                  color: sel ? Colors.white : ZovaColors.text2Dark,
                  fontSize: 13, fontWeight: sel ? FontWeight.w600 : FontWeight.w400)))));
          })),
        const SizedBox(height: 24),
        GestureDetector(
          onTap: () { if (_titleCtrl.text.trim().isEmpty) return; widget.onStart(_titleCtrl.text.trim(), _cat); },
          child: Container(width: double.infinity, height: 54,
            decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))]),
            child: const Center(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.videocam_rounded, color: Colors.white, size: 20), SizedBox(width: 8),
              Text('Démarrer le live 🔴', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
            ])))),
      ]),
    );
  }
}

class _Btn extends StatelessWidget {
  final IconData icon; final Color color; final VoidCallback onTap;
  const _Btn({required this.icon, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Padding(padding: const EdgeInsets.only(bottom: 16),
      child: Container(width: 46, height: 46,
        decoration: BoxDecoration(color: Colors.black38, shape: BoxShape.circle, border: Border.all(color: Colors.white12)),
        child: Icon(icon, color: color, size: 22))));
}

class _Msg { final String user, text; const _Msg(this.user, this.text); }

/// Animation de "signal de diffusion" : anneaux concentriques qui se propagent
/// vers l'extérieur en boucle, évoquant une onde radio en attente — pensé
/// spécifiquement pour l'identité ZOVA, pas un emprunt à une autre app.
class _SignalPulse extends StatefulWidget {
  const _SignalPulse();

  @override
  State<_SignalPulse> createState() => _SignalPulseState();
}

class _SignalPulseState extends State<_SignalPulse> with TickerProviderStateMixin {
  late final List<AnimationController> _ctrls;

  @override
  void initState() {
    super.initState();
    _ctrls = List.generate(3, (i) {
      final c = AnimationController(vsync: this, duration: const Duration(seconds: 2400 ~/ 1000 * 1))
        ..repeat();
      Future.delayed(Duration(milliseconds: i * 600), () {
        if (mounted) c.repeat();
      });
      return c;
    });
  }

  @override
  void dispose() {
    for (final c in _ctrls) { c.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140, height: 140,
      child: Stack(alignment: Alignment.center, children: [
        for (final ctrl in _ctrls)
          AnimatedBuilder(
            animation: ctrl,
            builder: (context, child) {
              final t = ctrl.value;
              return Opacity(
                opacity: (1 - t).clamp(0.0, 1.0) * 0.6,
                child: Transform.scale(
                  scale: 0.3 + t * 1.0,
                  child: Container(
                    width: 100, height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: ZovaColors.primary, width: 1.5),
                    ),
                  ),
                ),
              );
            },
          ),
        Container(
          width: 72, height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: ZovaColors.gradientPrimary,
            boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.4), blurRadius: 24, offset: const Offset(0, 8))],
          ),
          child: const Icon(Icons.podcasts_rounded, color: Colors.white, size: 32),
        ),
      ]),
    );
  }
}

// ── Gift Sheet (Viewer) ───────────────────────────────────────
class _GiftSheet extends StatefulWidget {
  final String liveId;
  final ZovaApi api;
  final void Function(Map<String, dynamic> gift) onGiftSent;
  const _GiftSheet({required this.liveId, required this.api, required this.onGiftSent});
  @override State<_GiftSheet> createState() => _GiftSheetState();
}

class _GiftSheetState extends State<_GiftSheet> {
  int _selectedIdx = -1;
  bool _sending = false;
  int _coins = 0;

  static const _gifts = [
    {'id': 'rose',     'emoji': '🌹', 'name': 'Rose',      'price': 1},
    {'id': 'heart',    'emoji': '❤️', 'name': 'Cœur',      'price': 5},
    {'id': 'crown',    'emoji': '👑', 'name': 'Couronne',   'price': 10},
    {'id': 'diamond',  'emoji': '💎', 'name': 'Diamant',    'price': 50},
    {'id': 'rocket',   'emoji': '🚀', 'name': 'Fusée',      'price': 100},
    {'id': 'lion',     'emoji': '🦁', 'name': 'Lion',       'price': 200},
    {'id': 'galaxy',   'emoji': '🌌', 'name': 'Galaxie',    'price': 500},
    {'id': 'fire',     'emoji': '🔥', 'name': 'Inferno',    'price': 1000},
  ];

  @override
  void initState() {
    super.initState();
    _loadCoins();
  }

  Future<void> _loadCoins() async {
    try {
      final res = await widget.api.getCoinBalance();
      final bal = int.tryParse(res['balance']?.toString() ?? '0') ?? 0;
      if (mounted) setState(() => _coins = bal);
    } catch (_) {}
  }

  Future<void> _send() async {
    if (_selectedIdx < 0 || _sending) return;
    final gift = _gifts[_selectedIdx];
    final price = gift['price'] as int;
    if (_coins < price) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Solde insuffisant. Rechargez vos coins !', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.red, behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ));
      return;
    }
    setState(() => _sending = true);
    try {
      await widget.api.sendGift(liveId: widget.liveId, giftId: gift['id'] as String, quantity: 1);
      setState(() => _coins -= price);
      widget.onGiftSent(gift);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('$e', style: const TextStyle(color: Colors.white)),
          backgroundColor: Colors.red, behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0C0C1A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).padding.bottom + 16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),

        // Header
        Row(children: [
          const Text('Envoyer un cadeau', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: ZovaColors.secondary.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: ZovaColors.secondary.withOpacity(0.4)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Text('🪙', style: TextStyle(fontSize: 14)),
              const SizedBox(width: 4),
              Text('$_coins', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
            ]),
          ),
        ]),
        const SizedBox(height: 16),

        // Gift Grid
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 0.78),
          itemCount: _gifts.length,
          itemBuilder: (_, i) {
            final gift = _gifts[i];
            final selected = _selectedIdx == i;
            return GestureDetector(
              onTap: () => setState(() => _selectedIdx = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  color: selected ? ZovaColors.secondary.withOpacity(0.15) : Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected ? ZovaColors.secondary : Colors.white10,
                    width: selected ? 2 : 1,
                  ),
                  boxShadow: selected ? [BoxShadow(color: ZovaColors.secondary.withOpacity(0.2), blurRadius: 10)] : [],
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(gift['emoji'] as String, style: TextStyle(fontSize: selected ? 32 : 28)),
                  const SizedBox(height: 4),
                  Text(gift['name'] as String, style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: selected ? FontWeight.w700 : FontWeight.w400)),
                  const SizedBox(height: 2),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text('🪙', style: TextStyle(fontSize: 9)),
                    const SizedBox(width: 2),
                    Text('${gift['price']}', style: GoogleFonts.dmSans(
                      color: selected ? ZovaColors.secondary : Colors.white54, fontSize: 11, fontWeight: FontWeight.w600)),
                  ]),
                ]),
              ),
            );
          },
        ),
        const SizedBox(height: 16),

        // Send button
        GestureDetector(
          onTap: _selectedIdx >= 0 ? _send : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: double.infinity, height: 52,
            decoration: BoxDecoration(
              gradient: _selectedIdx >= 0 ? ZovaColors.gradientPrimary : null,
              color: _selectedIdx < 0 ? Colors.white10 : null,
              borderRadius: BorderRadius.circular(16),
              boxShadow: _selectedIdx >= 0 ? [BoxShadow(color: ZovaColors.primary.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 6))] : [],
            ),
            child: Center(child: _sending
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : Text(
                  _selectedIdx >= 0 ? 'Envoyer ${_gifts[_selectedIdx]['emoji']}  (${_gifts[_selectedIdx]['price']} coins)' : 'Choisir un cadeau',
                  style: GoogleFonts.dmSans(color: _selectedIdx >= 0 ? Colors.white : Colors.white38, fontSize: 15, fontWeight: FontWeight.w700),
                )),
          ),
        ),
      ]),
    );
  }
}

// ── Gift Overlay Animation ────────────────────────────────────
class _GiftOverlay extends StatefulWidget {
  final Map<String, dynamic> gift;
  final VoidCallback onDone;
  const _GiftOverlay({required this.gift, required this.onDone});
  @override State<_GiftOverlay> createState() => _GiftOverlayState();
}

class _GiftOverlayState extends State<_GiftOverlay> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000));
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.3, end: 1.2).chain(CurveTween(curve: Curves.elasticOut)), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.2, end: 1.0).chain(CurveTween(curve: Curves.easeInOut)), weight: 20),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.5).chain(CurveTween(curve: Curves.easeIn)), weight: 20),
    ]).animate(_ctrl);
    _fade = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 30),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 30),
    ]).animate(_ctrl);
    _slide = Tween<Offset>(begin: const Offset(0, 0.3), end: const Offset(0, -0.2))
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _ctrl.forward().then((_) => widget.onDone());
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Opacity(
        opacity: _fade.value,
        child: SlideTransition(
          position: _slide,
          child: Center(
            child: Transform.scale(
              scale: _scale.value,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(widget.gift['emoji'] as String? ?? '🎁', style: const TextStyle(fontSize: 80)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black54, borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFFF2D87).withOpacity(0.5)),
                  ),
                  child: Text(
                    widget.gift['name'] as String? ?? 'Cadeau',
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ── PK Battle Bar (Dual-colored animated score bar & timer) ──
class _PKBattleBar extends StatelessWidget {
  final Map<String, dynamic> battle;
  const _PKBattleBar({required this.battle});

  @override
  Widget build(BuildContext context) {
    final hostPoints = (battle['host_points'] as num?)?.toInt() ?? 0;
    final challengerPoints = (battle['challenger_points'] as num?)?.toInt() ?? 0;
    final total = hostPoints + challengerPoints;
    final hostRatio = total == 0 ? 0.5 : (hostPoints / total).clamp(0.08, 0.92);
    final timeLeft = (battle['time_left_seconds'] as num?)?.toInt() ?? 0;
    final mins = timeLeft ~/ 60;
    final secs = timeLeft % 60;
    final timeStr = '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Host score (Blue)
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF007AFF),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('$hostPoints pts', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                  if (hostPoints >= challengerPoints && total > 0) ...[
                    const SizedBox(width: 4),
                    const Text('🔥', style: TextStyle(fontSize: 12)),
                  ],
                ],
              ),

              // Center: PK badge + Timer
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFFFF2D55), Color(0xFFFF9500)]),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('PK BATTLE', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                    const SizedBox(width: 6),
                    Text(timeStr, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),

              // Challenger score (Red)
              Row(
                children: [
                  if (challengerPoints > hostPoints) ...[
                    const Text('🔥', style: TextStyle(fontSize: 12)),
                    const SizedBox(width: 4),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF2D55),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('$challengerPoints pts', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Tug of war bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: Row(
                children: [
                  Expanded(
                    flex: (hostRatio * 100).toInt(),
                    child: Container(color: const Color(0xFF007AFF)),
                  ),
                  Container(width: 2, color: Colors.white),
                  Expanded(
                    flex: ((1.0 - hostRatio) * 100).toInt(),
                    child: Container(color: const Color(0xFFFF2D55)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
