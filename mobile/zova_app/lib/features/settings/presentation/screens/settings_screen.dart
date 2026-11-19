import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/api/zova_api.dart';
import '../../../profile/presentation/screens/verification_request_screen.dart';
import '../../../messages/presentation/screens/assistant_chat_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _privateAccount = false;
  bool _showActivity   = true;
  bool _darkMode       = true;
  String _language     = 'Français';

  final _languages = ['Français', 'English', 'Español', 'Portugais', 'Arabe', 'Wolof'];

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Background animé / espace profond avec lumières
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  colors: [Color(0xFF0F1B2A), Colors.black],
                  center: Alignment(-0.8, -0.6),
                  radius: 1.5,
                ),
              ),
            ),
          ),
          CustomScrollView(
            slivers: [
              SliverAppBar(
                backgroundColor: Colors.transparent,
                pinned: true,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Retour',
                ),
                title: const Text('Paramètres', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, fontFamily: 'Syne')),
                centerTitle: true,
              ),

              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                sliver: SliverList(delegate: SliverChildListDelegate([

                  // ── Profil (3D Parallax) ──
                  _buildUserCard(user),
                  const SizedBox(height: 24),

                  // ── Compte ──
                  _buildSection('Compte & Avantages', [
                    _buildNavTile(Icons.stars_rounded,             'Club VIP ZOVA Gold 👑', const Color(0xFFFFD700), () => context.push('/premium')),
                    _buildNavTile(Icons.person_outline_rounded,    'Modifier le profil',    ZovaColors.primary,    () => context.push('/profile')),
                    _buildNavTile(Icons.verified_outlined,         'Demander la certification', const Color(0xFF00E5FF), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VerificationRequestScreen()))),
                    _buildNavTile(Icons.lock_outline_rounded,      'Mot de passe',          ZovaColors.secondary,  () => _showChangePassword()),
                    _buildNavTile(Icons.security_outlined,         'Double authentification', const Color(0xFF00E5A0), () => _show2FA()),
                    _buildNavTile(Icons.devices_outlined,          'Appareils connectés',   const Color(0xFF29B6F6), () {}),
                  ]),
                  const SizedBox(height: 16),

                  // ── Confidentialité ──
                  _buildSection('Confidentialité', [
                    _buildSwitchTile(Icons.lock_rounded, 'Compte privé', ZovaColors.primary, _privateAccount,
                        (v) => setState(() => _privateAccount = v)),
                    _buildSwitchTile(Icons.visibility_rounded, 'Statut en ligne visible', ZovaColors.accent, _showActivity,
                        (v) => setState(() => _showActivity = v)),
                    _buildNavTile(Icons.block_rounded, 'Comptes bloqués', ZovaColors.error, () {}),
                    _buildNavTile(Icons.download_outlined, 'Télécharger mes données', const Color(0xFFFFB300), () {}),
                  ]),
                  const SizedBox(height: 16),

                  // ── Apparence & Langue ──
                  _buildSection('Apparence', [
                    _buildSwitchTile(Icons.dark_mode_rounded, 'Mode sombre', ZovaColors.primary, _darkMode,
                        (v) => setState(() => _darkMode = v)),
                    _buildNavTile(Icons.language_rounded, 'Langue : $_language', const Color(0xFF00BCD4),
                        () => _showLanguagePicker()),
                  ]),
                  const SizedBox(height: 16),

                  // ── Notifications (résumé) ──
                  _buildNavSection(Icons.notifications_outlined, 'Notifications', 'Gérer les alertes', ZovaColors.gold, () {}),
                  const SizedBox(height: 16),

                  // ── Support ──
                  _buildSection('Support & Assistance', [
                    _buildNavTile(Icons.auto_awesome_rounded,   'Assistant IA ZOVA',        ZovaColors.primary,     () async {
                      final result = await ref.read(zovaApiProvider).getAssistantConversationId();
                      final convId = result['conversationId'] as String?;
                      if (convId != null && mounted) {
                        Navigator.push(context, MaterialPageRoute(
                          builder: (_) => AssistantChatScreen(conversationId: convId)));
                      }
                    }),
                    _buildNavTile(Icons.help_outline_rounded,   'Centre d\'aide',          const Color(0xFF29B6F6), () {}),
                    _buildNavTile(Icons.bug_report_outlined,    'Signaler un problème',    ZovaColors.error,       () {}),
                    _buildNavTile(Icons.star_outline_rounded,   'Évaluer ZOVA',            ZovaColors.gold,        () {}),
                    _buildNavTile(Icons.info_outline_rounded,   'À propos',                ZovaColors.text2Dark,   () => _showAbout()),
                  ]),
                  const SizedBox(height: 24),

                  // ── Déconnexion ──
                  _buildLogoutButton(),
                  const SizedBox(height: 12),
                  _buildDangerButton(),
                  const SizedBox(height: 30),

                  Center(child: Text('ZOVA v2.0 • Fait en Afrique 🌍',
                    style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11))),
                ])),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Widgets ──────────────────────────────────────────────────

  Widget _buildUserCard(AuthUser? user) {
    return _ParallaxCard(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.1)),
          boxShadow: [
            BoxShadow(color: ZovaColors.primary.withOpacity(0.2), blurRadius: 40, spreadRadius: -10),
          ],
        ),
        child: Row(children: [
          Container(
            width: 60, height: 60,
            decoration: BoxDecoration(
              gradient: ZovaColors.gradientPrimary,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.5), blurRadius: 20)],
            ),
            child: Center(child: Text(
              (user?.username.isNotEmpty == true) ? user!.username[0].toUpperCase() : 'Z',
              style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800),
            )),
          ),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(user?.username ?? 'Utilisateur', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
            const SizedBox(height: 2),
            Text(user?.email ?? '', style: GoogleFonts.dmSans(color: ZovaColors.text3Dark, fontSize: 12)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF00E5FF), Color(0xFF00B4D8)]),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(user?.role.toUpperCase() ?? 'USER', style: const TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
            ),
          ])),
          const Icon(Icons.chevron_right_rounded, color: Colors.white54, size: 28),
        ]),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> items) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 12),
        child: Text(title.toUpperCase(), style: GoogleFonts.dmSans(color: ZovaColors.text3Dark, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
      ),
      Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.03),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Column(children: List.generate(items.length, (i) {
            return Column(children: [
              items[i],
              if (i < items.length - 1) Divider(height: 1, color: Colors.white.withOpacity(0.05), indent: 56),
            ]);
          })),
        ),
      ),
    ]);
  }

  Widget _buildNavSection(IconData icon, String title, String sub, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1520),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF1A2234)),
        ),
        child: Row(children: [
          Container(width: 36, height: 36,
            decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 18)),
          const SizedBox(width: 14),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: GoogleFonts.dmSans(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
            Text(sub, style: GoogleFonts.dmSans(color: ZovaColors.text3Dark, fontSize: 12)),
          ]),
          const Spacer(),
          const Icon(Icons.chevron_right_rounded, color: Color(0xFF3A3A5A), size: 18),
        ]),
      ),
    );
  }

  Widget _buildNavTile(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(children: [
          Container(width: 34, height: 34,
            decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(9)),
            child: Icon(icon, color: color, size: 17)),
          const SizedBox(width: 14),
          Expanded(child: Text(label, style: GoogleFonts.dmSans(color: Colors.white, fontSize: 14))),
          const Icon(Icons.chevron_right_rounded, color: Color(0xFF3A3A5A), size: 16),
        ]),
      ),
    );
  }

  Widget _buildSwitchTile(IconData icon, String label, Color color, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        Container(width: 36, height: 36,
          decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 18)),
        const SizedBox(width: 14),
        Expanded(child: Text(label, style: GoogleFonts.dmSans(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500))),
        GestureDetector(
          onTap: () => onChanged(!value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 48, height: 26,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              color: value ? color.withOpacity(0.2) : Colors.white.withOpacity(0.05),
              border: Border.all(color: value ? color.withOpacity(0.5) : Colors.white12),
              boxShadow: value ? [BoxShadow(color: color.withOpacity(0.4), blurRadius: 8)] : [],
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.all(2.0),
                child: Container(
                  width: 20, height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: value ? color : Colors.white54,
                    boxShadow: value ? [BoxShadow(color: color, blurRadius: 6)] : [],
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildLogoutButton() {
    return GestureDetector(
      onTap: () async {
        await ref.read(authStateProvider.notifier).logout();
        if (mounted) context.go('/login');
      },
      child: Container(
        width: double.infinity, height: 52,
        decoration: BoxDecoration(
          color: const Color(0xFF141B2A),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF1E2A3A)),
        ),
        child: const Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.logout_rounded, color: Colors.white, size: 18),
          SizedBox(width: 8),
          Text('Se déconnecter', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
        ])),
      ),
    );
  }

  Widget _buildDangerButton() {
    return GestureDetector(
      onTap: () => _showDeleteAccount(),
      child: Container(
        width: double.infinity, height: 52,
        decoration: BoxDecoration(
          color: ZovaColors.error.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: ZovaColors.error.withOpacity(0.3)),
        ),
        child: const Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.delete_forever_rounded, color: ZovaColors.error, size: 18),
          SizedBox(width: 8),
          Text('Supprimer mon compte', style: TextStyle(color: ZovaColors.error, fontSize: 15, fontWeight: FontWeight.w600)),
        ])),
      ),
    );
  }

  // ── Actions ──────────────────────────────────────────────────

  void _showChangePassword() {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => _BottomSheet(title: 'Changer le mot de passe', child: Column(children: [
        _SheetField(ctrl: ctrl, label: 'Nouveau mot de passe', icon: Icons.lock_outline_rounded, obscure: true),
        const SizedBox(height: 14),
        _SheetButton(label: 'Enregistrer', onTap: () {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Mot de passe mis à jour ✓'),
            backgroundColor: ZovaColors.success,
            behavior: SnackBarBehavior.floating,
          ));
        }),
      ])),
    );
  }

  void _show2FA() {
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent,
      builder: (_) => _BottomSheet(title: 'Double authentification (2FA)', child: Column(children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: ZovaColors.success.withOpacity(0.1), borderRadius: BorderRadius.circular(12),
            border: Border.all(color: ZovaColors.success.withOpacity(0.3))),
          child: const Row(children: [
            Icon(Icons.shield_rounded, color: ZovaColors.success, size: 20),
            SizedBox(width: 10),
            Expanded(child: Text('La 2FA protège votre compte. Une fois activée, un code vous sera demandé à chaque connexion.',
              style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4))),
          ]),
        ),
        const SizedBox(height: 16),
        _SheetButton(label: 'Activer la 2FA via SMS', onTap: () => Navigator.pop(context)),
      ])),
    );
  }

  void _showLanguagePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.6),
        decoration: const BoxDecoration(color: Color(0xFF0F1520), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          const Text('Choisir la langue', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: _languages.map((l) => GestureDetector(
                  onTap: () { setState(() => _language = l); Navigator.pop(context); },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                    decoration: BoxDecoration(
                      color: _language == l ? ZovaColors.primary.withOpacity(0.15) : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(children: [
                      Text(l, style: TextStyle(
                        color: _language == l ? ZovaColors.primary : Colors.white,
                        fontSize: 15,
                        fontWeight: _language == l ? FontWeight.w700 : FontWeight.w400)),
                      const Spacer(),
                      if (_language == l) const Icon(Icons.check_rounded, color: ZovaColors.primary, size: 18),
                    ]),
                  ),
                )).toList(),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  void _showAbout() {
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent,
      builder: (_) => _BottomSheet(title: 'À propos de ZOVA', child: Column(children: [
        ShaderMask(
          shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
          child: const Text('ZOVA', style: TextStyle(fontSize: 42, fontWeight: FontWeight.w900, color: Colors.white, fontFamily: 'Syne')),
        ),
        const SizedBox(height: 4),
        Text('Version 2.0.0', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 13)),
        const SizedBox(height: 12),
        Text('Première plateforme de Social Commerce, Live Shopping & Tontines d\'Afrique et du monde.',
          textAlign: TextAlign.center, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14, height: 1.5)),
        const SizedBox(height: 16),
        Text('Made in Africa 🌍', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12)),
      ])),
    );
  }

  void _showDeleteAccount() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF0F1520),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Supprimer le compte', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        content: Text('Cette action est irréversible. Toutes vos données seront supprimées.',
          style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context),
            child: Text('Annuler', style: TextStyle(color: ZovaColors.text2Dark))),
          TextButton(onPressed: () => Navigator.pop(context),
            child: const Text('Supprimer', style: TextStyle(color: ZovaColors.error, fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }
}

// ── 3D Parallax Widget ──────────────────────────────────────────
class _ParallaxCard extends StatefulWidget {
  final Widget child;
  const _ParallaxCard({required this.child});
  @override State<_ParallaxCard> createState() => _ParallaxCardState();
}

class _ParallaxCardState extends State<_ParallaxCard> {
  double _x = 0;
  double _y = 0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanUpdate: (details) {
        setState(() {
          _x += details.delta.dy * 0.01;
          _y -= details.delta.dx * 0.01;
          _x = _x.clamp(-0.2, 0.2);
          _y = _y.clamp(-0.2, 0.2);
        });
      },
      onPanEnd: (_) {
        setState(() {
          _x = 0;
          _y = 0;
        });
      },
      child: Transform(
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..rotateX(_x)
          ..rotateY(_y),
        alignment: FractionalOffset.center,
        child: widget.child,
      ),
    );
  }
}

// ── Sheet Helpers ──────────────────────────────────────────────
class _BottomSheet extends StatelessWidget {
  final String title;
  final Widget child;
  const _BottomSheet({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;
    final maxH = MediaQuery.of(context).size.height * 0.75;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxH),
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF0F1520),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.fromLTRB(20, 12, 20, viewInsets + 32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4,
            decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700),
                overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 30, height: 30,
                decoration: const BoxDecoration(color: Colors.white10, shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded, color: Colors.white, size: 14)),
            ),
          ]),
          const SizedBox(height: 20),
          Flexible(
            child: SingleChildScrollView(
              child: child,
            ),
          ),
        ]),
      ),
    );
  }
}

class _SheetField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final IconData icon;
  final bool obscure;
  const _SheetField({required this.ctrl, required this.label, required this.icon, this.obscure = false});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: const Color(0xFF141B2A), borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFF1E2A3A))),
    child: TextField(
      controller: ctrl, obscureText: obscure,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        hintText: label, hintStyle: const TextStyle(color: Color(0xFF5A5A7A)),
        prefixIcon: Icon(icon, color: const Color(0xFF5A5A7A), size: 18),
        border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    ),
  );
}

class _SheetButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _SheetButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(width: double.infinity, height: 52,
      decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.3), blurRadius: 16, offset: const Offset(0, 6))]),
      child: Center(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700))),
    ),
  );
}
