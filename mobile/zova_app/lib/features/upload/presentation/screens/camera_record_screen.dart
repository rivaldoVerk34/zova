import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

const _maxDuration = Duration(seconds: 60);

class CameraRecordScreen extends StatefulWidget {
  const CameraRecordScreen({super.key});
  @override
  State<CameraRecordScreen> createState() => _CameraRecordScreenState();
}

class _CameraRecordScreenState extends State<CameraRecordScreen> {
  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  int _cameraIndex = 0;
  bool _flashOn = false;
  bool _recording = false;
  bool _initializing = true;
  String? _error;
  Timer? _timer;
  Duration _elapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    _setup();
  }

  Future<void> _setup() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() { _error = 'Aucune caméra disponible'; _initializing = false; });
        return;
      }
      // Préférer la caméra arrière au démarrage
      _cameraIndex = _cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.back);
      if (_cameraIndex == -1) _cameraIndex = 0;
      await _initController(_cameraIndex);
    } catch (e) {
      if (mounted) setState(() { _error = 'Erreur caméra: $e'; _initializing = false; });
    }
  }

  Future<void> _initController(int index) async {
    final previous = _controller;
    _controller = CameraController(
      _cameras[index],
      ResolutionPreset.high,
      enableAudio: true,
    );
    try {
      await _controller!.initialize();
      await previous?.dispose();
      if (mounted) setState(() { _initializing = false; _error = null; });
    } catch (e) {
      if (mounted) setState(() { _error = 'Erreur initialisation: $e'; _initializing = false; });
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _recording) return;
    setState(() => _initializing = true);
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    await _initController(_cameraIndex);
  }

  Future<void> _toggleFlash() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    final previous = _flashOn;
    try {
      _flashOn = !_flashOn;
      await _controller!.setFlashMode(_flashOn ? FlashMode.torch : FlashMode.off);
      if (mounted) setState(() {});
    } catch (_) {
      _flashOn = previous; // revert : le flash n'a pas changé, l'icône ne doit pas mentir
      if (mounted) setState(() {});
    }
  }

  Future<void> _startRecording() async {
    if (_controller == null || !_controller!.value.isInitialized || _recording) return;
    try {
      await _controller!.startVideoRecording();
      _elapsed = Duration.zero;
      _timer = Timer.periodic(const Duration(milliseconds: 100), (t) {
        setState(() => _elapsed += const Duration(milliseconds: 100));
        if (_elapsed >= _maxDuration) _stopRecording();
      });
      if (mounted) setState(() => _recording = true);
    } catch (e) {
      if (mounted) setState(() => _error = 'Erreur démarrage enregistrement: $e');
    }
  }

  Future<void> _stopRecording() async {
    if (_controller == null || !_recording) return;
    _timer?.cancel();
    try {
      final file = await _controller!.stopVideoRecording();
      if (mounted) {
        setState(() => _recording = false);
        Navigator.of(context).pop(file.path);
      }
    } catch (e) {
      if (mounted) setState(() { _recording = false; _error = 'Erreur arrêt enregistrement: $e'; });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_initializing) {
      return const Center(child: CircularProgressIndicator(color: ZovaColors.primary));
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.videocam_off_rounded, color: Colors.white54, size: 48),
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.white70), textAlign: TextAlign.center),
            const SizedBox(height: 20),
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Retour')),
          ]),
        ),
      );
    }
    if (_controller == null || !_controller!.value.isInitialized) {
      return const SizedBox.shrink();
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        Center(child: CameraPreview(_controller!)),

        // Barre du haut : fermer + flash
        Positioned(
          top: 8, left: 8, right: 8,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _CircleIconButton(
                icon: Icons.close_rounded,
                onTap: _recording ? null : () => Navigator.of(context).pop(),
              ),
              if (_recording)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                  child: Text(
                    '${_elapsed.inSeconds}s / 60s',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              _CircleIconButton(
                icon: _flashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                onTap: _recording ? null : _toggleFlash,
              ),
            ],
          ),
        ),

        // Contrôles du bas
        Positioned(
          bottom: 24, left: 0, right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              const SizedBox(width: 48),
              _RecordButton(
                recording: _recording,
                progress: _elapsed.inMilliseconds / _maxDuration.inMilliseconds,
                onTap: _recording ? _stopRecording : _startRecording,
              ),
              _CircleIconButton(
                icon: Icons.cameraswitch_rounded,
                onTap: _recording ? null : _switchCamera,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _CircleIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44, height: 44,
        decoration: BoxDecoration(color: Colors.black45, shape: BoxShape.circle),
        child: Icon(icon, color: enabled ? Colors.white : Colors.white30, size: 22),
      ),
    );
  }
}

class _RecordButton extends StatelessWidget {
  final bool recording;
  final double progress;
  final VoidCallback onTap;
  const _RecordButton({required this.recording, required this.progress, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 78, height: 78,
        child: Stack(alignment: Alignment.center, children: [
          SizedBox(
            width: 78, height: 78,
            child: CircularProgressIndicator(
              value: progress.clamp(0, 1),
              strokeWidth: 4,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation(ZovaColors.primary),
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: recording ? 30 : 62,
            height: recording ? 30 : 62,
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(recording ? 8 : 31),
            ),
          ),
        ]),
      ),
    );
  }
}
