import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

/// Écran de sélection de musique de fond depuis la bibliothèque intégrée.
/// Retourne un Map (id, title, artist, url, duration_ms) via Navigator.pop,
/// ou null si l'utilisateur annule (aucune musique = son original conservé).
class MusicSelectScreen extends ConsumerStatefulWidget {
  const MusicSelectScreen({super.key});
  @override
  ConsumerState<MusicSelectScreen> createState() => _MusicSelectScreenState();
}

class _MusicSelectScreenState extends ConsumerState<MusicSelectScreen> {
  List<dynamic> _tracks = [];
  bool _loading = true;
  String? _error;
  String? _playingId;
  final _player = AudioPlayer();

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlay(Map<String, dynamic> track) async {
    final id = track['id']?.toString();
    final url = track['url']?.toString();
    if (id == null || url == null) return;

    if (_playingId == id) {
      await _player.pause();
      if (mounted) setState(() => _playingId = null);
      return;
    }

    try {
      await _player.stop();
      await _player.play(UrlSource(url));
      if (mounted) setState(() => _playingId = id);
    } catch (e) {
      if (mounted) setState(() => _error = 'Erreur lecture: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _fetch();
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingId = null);
    });
  }

  /// Sélectionne un fichier audio local. Pas de musicTrackId (pas en base) :
  /// on renvoie directement les infos locales, à mixer en local plus tard.
  static const int _maxAudioSizeBytes = 20 * 1024 * 1024; // 20 Mo

  Future<void> _pickLocalFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        withData: false,
      );
      final path = result?.files.single.path;
      if (path == null || !mounted) return;

      final sizeBytes = result!.files.single.size;
      if (sizeBytes > _maxAudioSizeBytes) {
        final sizeMb = (sizeBytes / (1024 * 1024)).toStringAsFixed(1);
        if (mounted) setState(() => _error = 'Fichier trop volumineux ($sizeMb Mo) — 20 Mo maximum');
        return;
      }

      Navigator.of(context).pop({
        'id': null, // pas de piste bibliothèque -> pas de music_track_id backend
        'title': result.files.single.name,
        'artist': null,
        'url': null,
        'localPath': path, // à utiliser pour le mix audio local (FFmpeg)
        'duration_ms': null,
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Erreur import fichier: $e');
    }
  }

  Future<void> _fetch() async {
    setState(() { _loading = true; _error = null; });
    try {
      final api = ref.read(zovaApiProvider);
      final tracks = await api.getMusicLibrary();
      if (mounted) setState(() { _tracks = tracks; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = 'Erreur chargement musiques: $e'; _loading = false; });
    }
  }

  String _formatDuration(int? ms) {
    if (ms == null) return '';
    final totalSeconds = (ms / 1000).round();
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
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
                onTap: () => Navigator.of(context).pop(),
                child: Container(width: 40, height: 40,
                  decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.close_rounded, color: Colors.white, size: 20)),
              ),
              const SizedBox(width: 16),
              const Text('Musique de fond', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, fontFamily: 'Syne')),
              const Spacer(),
              GestureDetector(
                onTap: _pickLocalFile,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(10)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.upload_file_rounded, color: ZovaColors.primary, size: 15),
                    const SizedBox(width: 5),
                    Text('Importer', style: TextStyle(color: ZovaColors.primary, fontSize: 13, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Text('Aucune', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14)),
              ),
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
    if (_tracks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.music_off_rounded, color: Colors.white38, size: 40),
            const SizedBox(height: 12),
            Text('Aucune musique disponible pour le moment', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14), textAlign: TextAlign.center),
          ]),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: _tracks.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final track = _tracks[index] as Map<String, dynamic>;
        final id = track['id']?.toString();
        final isPlaying = _playingId == id;

        return GestureDetector(
          onTap: () => Navigator.of(context).pop(track),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF0E0E18),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF1e1e2e)),
            ),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: track['cover_url'] != null
                    ? Image.network(track['cover_url'], width: 48, height: 48, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _defaultCover())
                    : _defaultCover(),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(track['title']?.toString() ?? 'Sans titre',
                    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(
                    [track['artist']?.toString(), _formatDuration(track['duration_ms'] as int?)]
                        .where((s) => s != null && s.isNotEmpty).join(' · '),
                    style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                  ),
                ]),
              ),
              GestureDetector(
                onTap: () => _togglePlay(track),
                child: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    gradient: isPlaying ? ZovaColors.gradientPrimary : null,
                    color: isPlaying ? null : const Color(0xFF131320),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white, size: 18),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }

  Widget _defaultCover() => Container(
    width: 48, height: 48,
    decoration: BoxDecoration(gradient: ZovaColors.gradientAccent, borderRadius: BorderRadius.circular(10)),
    child: const Icon(Icons.music_note_rounded, color: Colors.white, size: 22),
  );
}
