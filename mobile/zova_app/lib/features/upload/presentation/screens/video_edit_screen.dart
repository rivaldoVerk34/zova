import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:ffmpeg_kit_flutter_new_https/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_https/return_code.dart';
import 'package:flutter/material.dart';
import 'package:video_editor/video_editor.dart';
import '../../../../core/theme/app_theme.dart';
import 'music_select_screen.dart';

/// Filtres couleur appliqués via ColorFilter sur le player en preview.
/// La matrice correspondante est aussi utilisée par video_editor pour l'export final.
enum VideoFilterType { normal, blackWhite, sepia, vivid }

extension VideoFilterMatrix on VideoFilterType {
  String get label {
    switch (this) {
      case VideoFilterType.normal: return 'Normal';
      case VideoFilterType.blackWhite: return 'N&B';
      case VideoFilterType.sepia: return 'Sépia';
      case VideoFilterType.vivid: return 'Vif';
    }
  }

  List<double> get matrix {
    switch (this) {
      case VideoFilterType.normal:
        return [1,0,0,0,0, 0,1,0,0,0, 0,0,1,0,0, 0,0,0,1,0];
      case VideoFilterType.blackWhite:
        return [0.33,0.33,0.33,0,0, 0.33,0.33,0.33,0,0, 0.33,0.33,0.33,0,0, 0,0,0,1,0];
      case VideoFilterType.sepia:
        return [0.393,0.769,0.189,0,0, 0.349,0.686,0.168,0,0, 0.272,0.534,0.131,0,0, 0,0,0,1,0];
      case VideoFilterType.vivid:
        return [1.3,-0.15,-0.15,0,0, -0.15,1.3,-0.15,0,0, -0.15,-0.15,1.3,0,0, 0,0,0,1,0];
    }
  }

  /// Convertit la matrice (format Flutter ColorFilter, 4x5, sans offset ici)
  /// en filtre FFmpeg colorchannelmixer=rr:rg:rb:gr:gg:gb:br:bg:bb
  /// Valide uniquement parce que nos 4 matrices n'ont pas d'offset (colonne 5 = 0) —
  /// si un futur filtre en introduit un, ce mapping direct ne suffira plus.
  String get ffmpegColorChannelMixer {
    final m = matrix;
    return 'colorchannelmixer=${m[0]}:${m[1]}:${m[2]}:${m[5]}:${m[6]}:${m[7]}:${m[10]}:${m[11]}:${m[12]}';
  }
}

class VideoEditScreen extends StatefulWidget {
  final XFile videoFile;
  const VideoEditScreen({super.key, required this.videoFile});

  @override
  State<VideoEditScreen> createState() => _VideoEditScreenState();
}

class _VideoEditScreenState extends State<VideoEditScreen> {
  late VideoEditorController _controller;
  VideoFilterType _filter = VideoFilterType.normal;
  bool _initializing = true;
  bool _exporting = false;
  String? _error;
  Map<String, dynamic>? _selectedTrack;
  double _musicVolume = 0.25; // 0.0 (silencieux) à 1.0 (aussi fort que la voix)
  bool _cropEditing = false;
  double _exportProgress = 0.0;
  String _exportStageLabel = '';

  Future<void> _pickMusic() async {
    final track = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(builder: (_) => const MusicSelectScreen(), fullscreenDialog: true),
    );
    // track == null : soit annulé, soit "Aucune" tapé -> on efface la sélection existante.
    if (mounted) setState(() => _selectedTrack = track);
  }

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _controller = VideoEditorController.file(
      File(widget.videoFile.path),
      minDuration: const Duration(seconds: 1),
      maxDuration: const Duration(seconds: 60),
    );
    try {
      await _controller.initialize();
      if (mounted) setState(() => _initializing = false);
    } catch (e) {
      if (mounted) setState(() { _error = 'Erreur chargement vidéo: $e'; _initializing = false; });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    setState(() { _exporting = true; _error = null; });
    try {
      final exportedFile = await _runExport();
      if (mounted) {
        Navigator.of(context).pop({
          'file': exportedFile,
          'musicTrackId': _selectedTrack?['id']?.toString(),
        });
      }
    } catch (e) {
      if (mounted) setState(() { _error = 'Erreur export: $e'; _exporting = false; });
    }
  }

  /// Pipeline en 2 passes :
  ///  1) video_editor génère + exécute la commande FFmpeg pour trim/crop
  ///  2) si un filtre couleur est sélectionné, une 2e passe FFmpeg applique
  ///     colorchannelmixer sur le résultat de la passe 1
  /// Timeout global 90s (raisonnable pour 60s de vidéo sur device bas de gamme) :
  /// au-delà, ou en cas d'échec FFmpeg, on retombe sur le fichier ORIGINAL
  /// non édité plutôt que de bloquer la publication.
  Future<XFile> _runExport() async {
    try {
      return await _exportPipeline().timeout(const Duration(seconds: 90));
    } catch (e) {
      debugPrint('Export édition échoué, fallback fichier original: $e');
      return widget.videoFile;
    }
  }

  /// Exécute une commande FFmpeg en suivant sa progression réelle (via les
  /// statistiques de session) et met à jour _exportProgress dans la plage
  /// [stageStart, stageStart + stageWeight], propre à cette étape du pipeline.
  Future<ReturnCode?> _executeWithProgress(
    String command, int durationMs, double stageStart, double stageWeight,
  ) {
    final completer = Completer<ReturnCode?>();
    FFmpegKit.executeAsync(
      command,
      (session) async {
        final code = await session.getReturnCode();
        if (!completer.isCompleted) completer.complete(code);
      },
      (log) {},
      (statistics) {
        if (durationMs <= 0 || !mounted) return;
        final fraction = (statistics.getTime() / durationMs).clamp(0.0, 1.0);
        setState(() => _exportProgress = stageStart + fraction * stageWeight);
      },
    );
    return completer.future;
  }

  Future<XFile> _exportPipeline() async {
    final config = VideoFFmpegVideoEditorConfig(_controller);
    final execute = await config.getExecuteConfig();
    final durationMs = _controller.trimmedDuration.inMilliseconds;

    final hasFilter = _filter != VideoFilterType.normal;
    final musicSource = (_selectedTrack?['localPath'] as String?) ?? (_selectedTrack?['url'] as String?);
    final hasMusic = musicSource != null;

    // Poids égal par étape active : 1 seule étape = 100% pour elle, 3 étapes = ~33% chacune.
    final stageCount = 1 + (hasFilter ? 1 : 0) + (hasMusic ? 1 : 0);
    final stageWeight = 1.0 / stageCount;
    var stageIndex = 0;

    if (mounted) setState(() { _exportStageLabel = 'Découpage de la vidéo...'; _exportProgress = 0; });
    final trimCode = await _executeWithProgress(execute.command, durationMs, stageIndex * stageWeight, stageWeight);
    if (!ReturnCode.isSuccess(trimCode)) {
      throw Exception('Échec trim FFmpeg (code $trimCode)');
    }
    stageIndex++;

    String currentPath = execute.outputPath;

    if (hasFilter) {
      if (mounted) setState(() => _exportStageLabel = 'Application du filtre...');
      final filteredPath = currentPath.replaceFirst(RegExp(r'\.mp4$'), '_filtered.mp4');
      final vf = _filter.ffmpegColorChannelMixer;
      final filterCode = await _executeWithProgress(
        '-y -i "$currentPath" -vf "$vf" -c:a copy "$filteredPath"',
        durationMs, stageIndex * stageWeight, stageWeight,
      );
      if (!ReturnCode.isSuccess(filterCode)) {
        throw Exception('Échec filtre FFmpeg (code $filterCode)');
      }
      try { await File(currentPath).delete(); } catch (_) {}
      currentPath = filteredPath;
      stageIndex++;
    }

    if (!hasMusic) {
      if (mounted) setState(() => _exportProgress = 1.0);
      return XFile(currentPath);
    }

    if (mounted) setState(() => _exportStageLabel = 'Mixage audio...');
    final mixedPath = currentPath.replaceFirst(RegExp(r'\.mp4$'), '_mixed.mp4');
    final mixCode = await _executeWithProgress(
      '-y -i "$currentPath" -i "$musicSource" '
      '-filter_complex "[1:a]volume=$_musicVolume[music];[0:a][music]amix=inputs=2:duration=first:dropout_transition=2[aout]" '
      '-map 0:v -map "[aout]" -c:v copy -c:a aac -shortest "$mixedPath"',
      durationMs, stageIndex * stageWeight, stageWeight,
    );
    if (!ReturnCode.isSuccess(mixCode)) {
      debugPrint('Mix audio échoué (code $mixCode), vidéo conservée sans musique');
      if (mounted) setState(() => _exportProgress = 1.0);
      return XFile(currentPath);
    }

    try { await File(currentPath).delete(); } catch (_) {}
    if (mounted) setState(() => _exportProgress = 1.0);

    return XFile(mixedPath);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: SafeArea(
        child: _initializing
            ? const Center(child: CircularProgressIndicator(color: ZovaColors.primary))
            : _error != null
                ? _buildError()
                : _buildEditor(),
      ),
    );
  }

  Widget _buildError() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.error_outline_rounded, color: Colors.white54, size: 48),
        const SizedBox(height: 12),
        Text(_error!, style: const TextStyle(color: Colors.white70), textAlign: TextAlign.center),
        const SizedBox(height: 20),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Retour')),
      ]),
    ),
  );

  Widget _buildEditor() {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(children: [
          GestureDetector(
            onTap: _exporting ? null : () => Navigator.of(context).pop(),
            child: Container(width: 40, height: 40,
              decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.close_rounded, color: Colors.white, size: 20)),
          ),
          const Spacer(),
          const Text('Modifier', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
          const Spacer(),
          GestureDetector(
            onTap: _exporting ? null : () => setState(() => _cropEditing = !_cropEditing),
            child: Container(
              width: 40, height: 40,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: _cropEditing ? ZovaColors.primary.withOpacity(0.2) : const Color(0xFF131320),
                borderRadius: BorderRadius.circular(12),
                border: _cropEditing ? Border.all(color: ZovaColors.primary, width: 1.5) : null,
              ),
              child: Icon(Icons.crop_rounded, color: _cropEditing ? ZovaColors.primary : Colors.white, size: 20),
            ),
          ),
          GestureDetector(
            onTap: _exporting ? null : _export,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                gradient: _exporting ? null : ZovaColors.gradientPrimary,
                color: _exporting ? const Color(0xFF131320) : null,
                borderRadius: BorderRadius.circular(20),
              ),
              child: _exporting
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Suivant', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
            ),
          ),
        ]),
      ),

      if (_exporting)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_exportStageLabel, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12)),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: _exportProgress,
                minHeight: 4,
                backgroundColor: const Color(0xFF1e1e2e),
                valueColor: const AlwaysStoppedAnimation(ZovaColors.primary),
              ),
            ),
          ]),
        ),

      Expanded(
        child: Center(
          child: _cropEditing
              ? CropGridViewer.edit(controller: _controller)
              : ColorFiltered(
                  colorFilter: ColorFilter.matrix(_filter.matrix),
                  child: CropGridViewer.preview(controller: _controller),
                ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: TrimSlider(
          controller: _controller,
          height: 60,
          horizontalMargin: 16,
        ),
      ),
      SizedBox(
        height: 90,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: VideoFilterType.values.map((f) => _FilterThumb(
            filter: f,
            selected: f == _filter,
            onTap: () => setState(() => _filter = f),
          )).toList(),
        ),
      ),

      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: GestureDetector(
          onTap: _pickMusic,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF0E0E18),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF1e1e2e)),
            ),
            child: Row(children: [
              Icon(Icons.music_note_rounded,
                color: _selectedTrack != null ? ZovaColors.primary : ZovaColors.text2Dark, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _selectedTrack != null
                      ? '${_selectedTrack!['title'] ?? 'Musique'} — ${_selectedTrack!['artist'] ?? ''}'
                      : 'Ajouter une musique de fond',
                  style: TextStyle(
                    color: _selectedTrack != null ? Colors.white : ZovaColors.text2Dark,
                    fontSize: 13, fontWeight: _selectedTrack != null ? FontWeight.w600 : FontWeight.w400,
                  ),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white38, size: 18),
            ]),
          ),
        ),
      ),

      if (_selectedTrack != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(children: [
            const Icon(Icons.volume_down_rounded, color: Colors.white38, size: 18),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: ZovaColors.primary,
                  inactiveTrackColor: const Color(0xFF1e1e2e),
                  thumbColor: ZovaColors.primary,
                  overlayColor: ZovaColors.primary.withOpacity(0.2),
                  trackHeight: 3,
                ),
                child: Slider(
                  value: _musicVolume,
                  min: 0.0,
                  max: 1.0,
                  onChanged: (v) => setState(() => _musicVolume = v),
                ),
              ),
            ),
            const Icon(Icons.volume_up_rounded, color: Colors.white38, size: 18),
          ]),
        ),

      if (_error != null)
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(_error!, style: const TextStyle(color: ZovaColors.error, fontSize: 13)),
        ),
      const SizedBox(height: 12),
    ]);
  }
}

class _FilterThumb extends StatelessWidget {
  final VideoFilterType filter;
  final bool selected;
  final VoidCallback onTap;
  const _FilterThumb({required this.filter, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Column(children: [
        Container(
          width: 56, height: 56,
          decoration: BoxDecoration(
            gradient: selected ? ZovaColors.gradientPrimary : null,
            color: selected ? null : const Color(0xFF131320),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? Colors.transparent : const Color(0xFF1e1e2e), width: 1.5),
          ),
          child: ColorFiltered(
            colorFilter: ColorFilter.matrix(filter.matrix),
            child: const Icon(Icons.image_rounded, color: Colors.white70, size: 26),
          ),
        ),
        const SizedBox(height: 6),
        Text(filter.label, style: TextStyle(
          color: selected ? Colors.white : ZovaColors.text2Dark,
          fontSize: 11, fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        )),
      ]),
    ),
  );
}
