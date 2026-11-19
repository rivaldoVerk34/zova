import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';
import 'camera_record_screen.dart';
import 'video_edit_screen.dart';

class UploadScreen extends ConsumerStatefulWidget {
  const UploadScreen({super.key});
  @override ConsumerState<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends ConsumerState<UploadScreen> {
  final _titleCtrl = TextEditingController();
  final _descCtrl  = TextEditingController();
  final _tagCtrl   = TextEditingController();

  File?   _videoFile;
  String? _videoPath;
  String? _videoMimeType;
  String? _musicTrackId;
  bool    _uploading   = false;
  double  _progress    = 0;
  String  _visibility  = 'public';
  bool    _allowComments = true;
  bool    _allowDuet     = true;
  List<String> _hashtags = [];
  String? _error;
  String? _success;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _tagCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 10),
      );
      if (picked != null && mounted) {
        // Étape d'édition (trim + compression FFmpeg + filtres couleur + musique) avant upload
        final result = await Navigator.of(context).push<Map<String, dynamic>>(
          MaterialPageRoute(builder: (_) => VideoEditScreen(videoFile: picked), fullscreenDialog: true),
        );
        final file = (result?['file'] as XFile?) ?? picked;
        final musicTrackId = result?['musicTrackId'] as String?;

        if (mounted) {
          setState(() {
            _videoPath     = file.path;
            _videoMimeType = file.mimeType;
            _videoFile     = File(file.path);
            _musicTrackId  = musicTrackId;
            _error         = null;
          });
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Erreur sélection vidéo: $e');
    }
  }

  Future<void> _pickFromCamera() async {
    try {
      final rawFile = await Navigator.of(context).push<XFile>(
        MaterialPageRoute(builder: (_) => const CameraRecordScreen(), fullscreenDialog: true),
      );
      if (rawFile == null || !mounted) return;

      // Étape d'édition (trim toujours proposé + filtres couleur) avant upload.
      // VideoEditScreen renvoie {'file': XFile, 'musicTrackId': String?} ou null si annulé.
      final result = await Navigator.of(context).push<Map<String, dynamic>>(
        MaterialPageRoute(builder: (_) => VideoEditScreen(videoFile: rawFile), fullscreenDialog: true),
      );
      final file = (result?['file'] as XFile?) ?? rawFile; // si annulé, on garde la vidéo brute
      final musicTrackId = result?['musicTrackId'] as String?;
      if (mounted) {
        setState(() {
          _videoPath     = file.path;
          _videoMimeType = file.mimeType;
          _videoFile     = File(file.path);
          _musicTrackId  = musicTrackId;
          _error         = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Erreur caméra: $e');
    }
  }

  void _addHashtag() {
    final tag = _tagCtrl.text.trim().toLowerCase().replaceAll('#', '').replaceAll(' ', '');
    if (tag.isNotEmpty && !_hashtags.contains(tag) && _hashtags.length < 10) {
      setState(() { _hashtags.add(tag); _tagCtrl.clear(); });
    }
  }

  void _removeHashtag(String tag) => setState(() => _hashtags.remove(tag));

  Future<void> _upload() async {
    if (_videoFile == null && _videoPath == null) {
      setState(() => _error = 'Sélectionne une vidéo d\'abord'); return;
    }
    if (_titleCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Le titre est obligatoire'); return;
    }
    if (_titleCtrl.text.trim().length < 3) {
      setState(() => _error = 'Titre minimum 3 caractères'); return;
    }

    setState(() { _uploading = true; _error = null; _progress = 0; });

    try {
      final api = ref.read(zovaApiProvider);
      await api.uploadVideo(
        filePath: _videoPath!,
        mimeType: _videoMimeType,
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        hashtags: _hashtags,
        visibility: _visibility,
        allowComments: _allowComments,
        allowDuet: _allowDuet,
        musicTrackId: _musicTrackId,
        onProgress: (p) { if (mounted) setState(() => _progress = p); },
      );

      if (mounted) {
        setState(() { _success = '🎉 Vidéo publiée avec succès !'; _uploading = false; });
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) context.go('/feed');
      }
    } catch (e) {
      if (mounted) setState(() {
        _error    = 'Erreur upload: ${e.toString().replaceAll('Exception: ', '')}';
        _uploading = false;
        _progress  = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: Column(children: [
        // Header
        Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 8, left: 16, right: 16, bottom: 16),
          decoration: const BoxDecoration(color: const Color(0xFF0E0E18), border: Border(bottom: BorderSide(color: const Color(0xFF1e1e2e)))),
          child: Row(children: [
            GestureDetector(
              onTap: () => context.go('/feed'),
              child: Container(width: 40, height: 40,
                decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1e1e2e))),
                child: const Icon(Icons.close_rounded, color: Colors.white, size: 20)),
            ),
            const SizedBox(width: 16),
            const Text('Nouvelle vidéo', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, fontFamily: 'Syne')),
            const Spacer(),
            if (!_uploading && _videoFile != null)
              GestureDetector(
                onTap: _upload,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(20)),
                  child: const Text('Publier', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                ),
              ),
          ]),
        ),

        Expanded(child: _uploading
          ? _UploadProgress(progress: _progress)
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

                // Zone sélection vidéo
                if (_videoFile == null) ...[
                  GestureDetector(
                    onTap: _showSourceSheet,
                    child: Container(
                      width: double.infinity, height: 220,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0E0E18),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: ZovaColors.primary.withOpacity(0.4), width: 1.5, style: BorderStyle.solid),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Container(
                          width: 70, height: 70,
                          decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
                          child: const Icon(Icons.add_rounded, color: Colors.white, size: 36),
                        ),
                        const SizedBox(height: 16),
                        const Text('Sélectionner une vidéo', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Text('Galerie ou caméra — Max 500MB', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13)),
                        const SizedBox(height: 16),
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          _FormatBadge('MP4'), const SizedBox(width: 8),
                          _FormatBadge('MOV'), const SizedBox(width: 8),
                          _FormatBadge('AVI'), const SizedBox(width: 8),
                          _FormatBadge('MKV'),
                        ]),
                      ]),
                    ),
                  ),
                ] else ...[
                  // Aperçu vidéo sélectionnée
                  Container(
                    width: double.infinity, height: 220,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF1a0533), Color(0xFF0d1a2e)]),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Stack(children: [
                      const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text('🎬', style: TextStyle(fontSize: 64)),
                        SizedBox(height: 12),
                        Text('Vidéo sélectionnée ✅', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                      ])),
                      Positioned(top: 12, right: 12, child: GestureDetector(
                        onTap: () => setState(() { _videoFile = null; _videoPath = null; }),
                        child: Container(width: 34, height: 34,
                          decoration: BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                          child: const Icon(Icons.close_rounded, color: Colors.white, size: 18)),
                      )),
                      Positioned(bottom: 12, left: 12, child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: ZovaColors.success.withOpacity(0.2), borderRadius: BorderRadius.circular(8), border: Border.all(color: ZovaColors.success.withOpacity(0.4))),
                        child: Row(children: [
                          const Icon(Icons.check_circle_rounded, color: ZovaColors.success, size: 14),
                          const SizedBox(width: 4),
                          Text(_videoPath?.split('/').last ?? 'video.mp4',
                            style: const TextStyle(color: ZovaColors.success, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                        ]),
                      )),
                      Positioned(bottom: 12, right: 12, child: GestureDetector(
                        onTap: _showSourceSheet,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                          child: const Text('Changer', style: TextStyle(color: Colors.white, fontSize: 11)),
                        ),
                      )),
                    ]),
                  ),
                ],

                const SizedBox(height: 24),

                // Titre
                Text('Titre *', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextField(
                  controller: _titleCtrl,
                  maxLength:  100,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText:  'Donne un titre accrocheur à ta vidéo...',
                    hintStyle: TextStyle(color: ZovaColors.text3Dark),
                    filled:    true, fillColor: const Color(0xFF131320),
                    counterStyle: TextStyle(color: ZovaColors.text3Dark),
                    border:    OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: const Color(0xFF1e1e2e))),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: const Color(0xFF1e1e2e))),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.primary, width: 1.5)),
                    contentPadding: const EdgeInsets.all(14),
                  ),
                ),

                const SizedBox(height: 16),

                // Description
                Text('Description', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextField(
                  controller: _descCtrl,
                  maxLines:   3,
                  maxLength:  500,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText:  'Décris ta vidéo, ajoute des détails...',
                    hintStyle: TextStyle(color: ZovaColors.text3Dark),
                    filled:    true, fillColor: const Color(0xFF131320),
                    counterStyle: TextStyle(color: ZovaColors.text3Dark),
                    border:    OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: const Color(0xFF1e1e2e))),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: const Color(0xFF1e1e2e))),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.primary, width: 1.5)),
                    contentPadding: const EdgeInsets.all(14),
                  ),
                ),

                const SizedBox(height: 16),

                // Hashtags
                Text('Hashtags', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: TextField(
                    controller: _tagCtrl,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    onSubmitted: (_) => _addHashtag(),
                    decoration: InputDecoration(
                      hintText:  'fashion, lifestyle, trending...',
                      hintStyle: TextStyle(color: ZovaColors.text3Dark),
                      prefixText: '#',
                      prefixStyle: const TextStyle(color: ZovaColors.primary, fontWeight: FontWeight.w600),
                      filled:    true, fillColor: const Color(0xFF131320),
                      border:    OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: const Color(0xFF1e1e2e))),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: const Color(0xFF1e1e2e))),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.primary, width: 1.5)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    ),
                  )),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _addHashtag,
                    child: Container(width: 46, height: 48,
                      decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.add_rounded, color: Colors.white, size: 22)),
                  ),
                ]),

                if (_hashtags.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 6, children: _hashtags.map((tag) =>
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: ZovaColors.primary.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: ZovaColors.primary.withOpacity(0.3)),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text('#$tag', style: const TextStyle(color: ZovaColors.primary, fontSize: 13, fontWeight: FontWeight.w500)),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () => _removeHashtag(tag),
                          child: const Icon(Icons.close_rounded, color: ZovaColors.primary, size: 14),
                        ),
                      ]),
                    ),
                  ).toList()),
                ],

                const SizedBox(height: 20),

                // Visibilité
                Text('Visibilité', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
                  child: Column(children: [
                    _VisibilityOption('public',    '🌍 Tout le monde',      'Visible par tous les utilisateurs',      _visibility, (v) => setState(() => _visibility = v)),
                    const Divider(color: const Color(0xFF1e1e2e), height: 1),
                    _VisibilityOption('followers', '👥 Abonnés seulement',  'Uniquement tes abonnés peuvent voir',    _visibility, (v) => setState(() => _visibility = v)),
                    const Divider(color: const Color(0xFF1e1e2e), height: 1),
                    _VisibilityOption('private',   '🔒 Privé',             'Seulement toi',                          _visibility, (v) => setState(() => _visibility = v)),
                  ]),
                ),

                const SizedBox(height: 20),

                // Options
                Text('Options', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
                  child: Column(children: [
                    _SwitchOption(
                      icon: Icons.comment_outlined,
                      label: 'Autoriser les commentaires',
                      value: _allowComments,
                      onChanged: (v) => setState(() => _allowComments = v),
                    ),
                    const Divider(color: const Color(0xFF1e1e2e), height: 1),
                    _SwitchOption(
                      icon: Icons.content_copy_outlined,
                      label: 'Autoriser les duets',
                      value: _allowDuet,
                      onChanged: (v) => setState(() => _allowDuet = v),
                    ),
                  ]),
                ),

                // Erreur
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: ZovaColors.error.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: ZovaColors.error.withOpacity(0.3))),
                    child: Row(children: [
                      const Icon(Icons.error_outline_rounded, color: ZovaColors.error, size: 16),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_error!, style: const TextStyle(color: ZovaColors.error, fontSize: 13))),
                    ]),
                  ),
                ],

                // Succès
                if (_success != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: ZovaColors.success.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: ZovaColors.success.withOpacity(0.3))),
                    child: Row(children: [
                      const Icon(Icons.check_circle_outline_rounded, color: ZovaColors.success, size: 16),
                      const SizedBox(width: 8),
                      Text(_success!, style: const TextStyle(color: ZovaColors.success, fontSize: 13, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ],

                const SizedBox(height: 24),

                // Bouton publier
                GestureDetector(
                  onTap: _upload,
                  child: Container(
                    width: double.infinity, height: 54,
                    decoration: BoxDecoration(
                      gradient: _videoFile != null ? ZovaColors.gradientPrimary : null,
                      color: _videoFile == null ? const Color(0xFF131320) : null,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: _videoFile != null ? [BoxShadow(color: ZovaColors.primary.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))] : [],
                    ),
                    child: Center(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.rocket_launch_rounded, color: _videoFile != null ? Colors.white : ZovaColors.text3Dark, size: 20),
                      const SizedBox(width: 8),
                      Text('Publier la vidéo', style: TextStyle(
                        color: _videoFile != null ? Colors.white : ZovaColors.text3Dark,
                        fontSize: 16, fontWeight: FontWeight.w600,
                      )),
                    ])),
                  ),
                ),

                const SizedBox(height: 40),
              ]),
            ),
        ),
      ]),
    );
  }

  void _showSourceSheet() => showModalBottomSheet(
    context: context, backgroundColor: Colors.transparent,
    builder: (_) => Container(
      decoration: const BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).padding.bottom + 24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFF1e1e2e), borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 20),
        const Text('Sélectionner une vidéo', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 20),
        GestureDetector(
          onTap: () { Navigator.pop(context); _pickVideo(); },
          child: Container(
            width: double.infinity, padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
            child: Row(children: [
              Container(width: 48, height: 48, decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.photo_library_rounded, color: Colors.white, size: 24)),
              const SizedBox(width: 14),
              const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Galerie', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                Text('Choisir depuis tes photos', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12)),
              ]),
              const Spacer(),
              const Icon(Icons.arrow_forward_ios_rounded, color: ZovaColors.text3Dark, size: 14),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: () { Navigator.pop(context); _pickFromCamera(); },
          child: Container(
            width: double.infinity, padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
            child: Row(children: [
              Container(width: 48, height: 48, decoration: BoxDecoration(gradient: ZovaColors.gradientAccent, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.videocam_rounded, color: Colors.white, size: 24)),
              const SizedBox(width: 14),
              const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Caméra', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                Text('Enregistrer une nouvelle vidéo', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12)),
              ]),
              const Spacer(),
              const Icon(Icons.arrow_forward_ios_rounded, color: ZovaColors.text3Dark, size: 14),
            ]),
          ),
        ),
      ]),
    ),
  );
}

// ── Progress upload ───────────────────────────────────────────
class _UploadProgress extends StatelessWidget {
  final double progress;
  const _UploadProgress({required this.progress});

  @override
  Widget build(BuildContext context) => Center(child: Padding(
    padding: const EdgeInsets.all(40),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(
        width: 100, height: 100,
        decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.4), blurRadius: 30, offset: const Offset(0, 10))]),
        child: Center(child: Text('${(progress * 100).toInt()}%',
          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, fontFamily: 'Syne'))),
      ),
      const SizedBox(height: 32),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: progress, minHeight: 6,
          backgroundColor: const Color(0xFF1e1e2e),
          valueColor: const AlwaysStoppedAnimation(ZovaColors.primary),
        ),
      ),
      const SizedBox(height: 20),
      Text(
        progress < 0.3 ? 'Préparation de la vidéo...' :
        progress < 0.6 ? 'Upload en cours...' :
        progress < 0.9 ? 'Traitement...' : 'Finalisation...',
        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 8),
      Text('Ne ferme pas l\'app', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13)),
    ]),
  ));
}

// ── Widgets helpers ───────────────────────────────────────────
class _FormatBadge extends StatelessWidget {
  final String format;
  const _FormatBadge(this.format);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: const Color(0xFF1e1e2e), borderRadius: BorderRadius.circular(6)),
    child: Text(format, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 11, fontWeight: FontWeight.w500)),
  );
}

class _VisibilityOption extends StatelessWidget {
  final String value, label, desc, selected;
  final ValueChanged<String> onSelect;
  const _VisibilityOption(this.value, this.label, this.desc, this.selected, this.onSelect);
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => onSelect(value),
    child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(color: selected == value ? Colors.white : ZovaColors.text2Dark, fontSize: 14, fontWeight: selected == value ? FontWeight.w600 : FontWeight.w400)),
          Text(desc, style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
        ])),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 22, height: 22,
          decoration: BoxDecoration(
            gradient: selected == value ? ZovaColors.gradientPrimary : null,
            color: selected == value ? null : Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(color: selected == value ? Colors.transparent : const Color(0xFF1e1e2e), width: 1.5),
          ),
          child: selected == value ? const Icon(Icons.check_rounded, color: Colors.white, size: 14) : null,
        ),
      ]),
    ),
  );
}

class _SwitchOption extends StatelessWidget {
  final IconData icon; final String label; final bool value; final ValueChanged<bool> onChanged;
  const _SwitchOption({required this.icon, required this.label, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(children: [
      Icon(icon, color: ZovaColors.text2Dark, size: 20),
      const SizedBox(width: 12),
      Text(label, style: const TextStyle(color: Colors.white, fontSize: 14)),
      const Spacer(),
      Switch(
        value: value, onChanged: onChanged,
        activeColor: ZovaColors.primary,
        trackColor: MaterialStateProperty.resolveWith((s) => s.contains(MaterialState.selected) ? ZovaColors.primary.withOpacity(0.3) : const Color(0xFF1e1e2e)),
      ),
    ]),
  );
}
