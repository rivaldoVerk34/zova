import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';
import '../../../../core/providers/auth_provider.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final String conversationId, otherUserId, otherUsername;
  final bool otherVerified;
  const ChatScreen({super.key, required this.conversationId, required this.otherUserId, required this.otherUsername, required this.otherVerified});
  @override ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _msgCtrl   = TextEditingController();
  final _scroll    = ScrollController();
  final _audioPlayer = AudioPlayer();
  String? _playingVoiceUrl;
  List<dynamic> _messages = [];
  bool _loading  = true;
  bool _sending  = false;

  @override
  void initState() {
    super.initState();
    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingVoiceUrl = null);
    });
    _load();
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _msgCtrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _toggleVoicePlay(String url) async {
    if (_playingVoiceUrl == url) {
      await _audioPlayer.stop();
      if (mounted) setState(() => _playingVoiceUrl = null);
    } else {
      await _audioPlayer.play(UrlSource(url));
      if (mounted) setState(() => _playingVoiceUrl = url);
    }
  }

  Future<void> _pickAndSendVoice() async {
    final picked = await FilePicker.platform.pickFiles(type: FileType.audio, withData: true);
    if (picked == null || picked.files.isEmpty) return;
    final file = picked.files.first;
    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) return;
    setState(() => _sending = true);
    try {
      final msg = await ref.read(zovaApiProvider).sendVoiceMessage(
        recipientId: widget.otherUserId,
        audioBytes: bytes,
        fileName: file.name,
      );
      if (mounted) {
        setState(() {
          _messages.add(msg);
          _sending = false;
        });
        _scrollBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur note vocale: $e')),
        );
      }
    }
  }

  Future<void> _load() async {
    try {
      final data = await ref.read(zovaApiProvider).getMessages(widget.conversationId);
      if (mounted) {
        setState(() { _messages = data; _loading = false; });
        _scrollBottom();
      }
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _send() async {
    if (_msgCtrl.text.trim().isEmpty || _sending) return;
    final content = _msgCtrl.text.trim();
    _msgCtrl.clear();

    // Optimistic update
    final user = ref.read(authStateProvider);
    final tempMsg = {
      'id': DateTime.now().toString(),
      'content': content,
      'sender_id': user?.id ?? '',
      'sender_username': user?.username ?? '',
      'is_read': false,
      'created_at': DateTime.now().toIso8601String(),
      '_pending': true,
    };
    setState(() { _messages.add(tempMsg); _sending = true; });
    _scrollBottom();

    try {
      await ref.read(zovaApiProvider).sendMessage(widget.otherUserId, content);
      await _load();
    } catch (e) {
      // Rollback
      if (mounted) setState(() => _messages.remove(tempMsg));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: Column(children: [

        // Header
        Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 8, left: 8, right: 16, bottom: 12),
          decoration: const BoxDecoration(color: const Color(0xFF0E0E18), border: Border(bottom: BorderSide(color: const Color(0xFF1e1e2e)))),
          child: Row(children: [
            IconButton(
              onPressed: () => Navigator.pop(context),
              tooltip: 'Retour',
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20)),
            Container(width: 40, height: 40,
              decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
              child: Center(child: Text(widget.otherUsername[0].toUpperCase(),
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800, fontFamily: 'Syne')))),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('@${widget.otherUsername}', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                if (widget.otherVerified) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.verified_rounded, color: ZovaColors.primary, size: 14),
                ],
              ]),
              Text('En ligne', style: GoogleFonts.dmSans(color: ZovaColors.success, fontSize: 11)),
            ]),
            const Spacer(),
            IconButton(onPressed: () {}, tooltip: 'Appel vidéo', icon: Icon(Icons.videocam_rounded, color: ZovaColors.primary, size: 24)),
            IconButton(onPressed: () {}, tooltip: 'Appel audio', icon: Icon(Icons.call_rounded, color: ZovaColors.primary, size: 22)),
          ]),
        ),

        // Messages
        Expanded(child: _loading
          ? const Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2))
          : _messages.isEmpty
            ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Text('👋', style: TextStyle(fontSize: 48)),
                const SizedBox(height: 12),
                Text('Dis bonjour à @${widget.otherUsername} !', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14)),
              ]))
            : ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                itemCount: _messages.length,
                itemBuilder: (_, i) {
                  final msg     = _messages[i] as Map<String,dynamic>;
                  final isMe    = msg['sender_id'] == user?.id;
                  final content = msg['content']   as String? ?? '';
                  final time    = _formatTime(msg['created_at'] as String? ?? '');
                  final pending = msg['_pending']  as bool?   ?? false;
                  final isRead  = msg['is_read']   as bool?   ?? false;
                  final voiceUrl = (msg['voiceNoteUrl'] ?? msg['voice_note_url']) as String?;
                  final isPlaying = voiceUrl != null && _playingVoiceUrl == voiceUrl;

                  // Séparateur de date
                  Widget? dateSep;
                  if (i == 0 || _isDifferentDay(_messages[i-1]['created_at'] as String?, msg['created_at'] as String?)) {
                    dateSep = Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Center(child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(10)),
                        child: Text(_formatDate(msg['created_at'] as String? ?? ''),
                          style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
                      )),
                    );
                  }

                  return Column(children: [
                    if (dateSep != null) dateSep,
                    Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: EdgeInsets.only(
                          bottom: 4,
                          left:  isMe ? 60 : 0,
                          right: isMe ? 0  : 60,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          gradient: isMe ? ZovaColors.gradientPrimary : null,
                          color:    isMe ? null : const Color(0xFF0E0E18),
                          borderRadius: BorderRadius.only(
                            topLeft:     const Radius.circular(18),
                            topRight:    const Radius.circular(18),
                            bottomLeft:  Radius.circular(isMe ? 18 : 4),
                            bottomRight: Radius.circular(isMe ? 4  : 18),
                          ),
                          border: isMe ? null : Border.all(color: const Color(0xFF1e1e2e)),
                        ),
                        child: Column(crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
                          if (voiceUrl != null && voiceUrl.isNotEmpty)
                            GestureDetector(
                              onTap: () => _toggleVoicePlay(voiceUrl),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_filled_rounded,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    isPlaying ? 'Lecture audio…' : '🎤 Note vocale',
                                    style: GoogleFonts.dmSans(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            )
                          else
                            Text(content, style: GoogleFonts.dmSans(
                              color: isMe ? Colors.white : Colors.white,
                              fontSize: 14, height: 1.4)),
                          const SizedBox(height: 4),
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            Text(time, style: GoogleFonts.dmSans(
                              color: isMe ? Colors.white60 : ZovaColors.text3Dark,
                              fontSize: 10)),
                            if (isMe) ...[
                              const SizedBox(width: 4),
                              Icon(
                                pending ? Icons.access_time_rounded : isRead ? Icons.done_all_rounded : Icons.done_rounded,
                                size: 12,
                                color: isRead ? ZovaColors.accent : Colors.white60,
                              ),
                            ],
                          ]),
                        ]),
                      ),
                    ),
                  ]);
                },
              ),
        ),

        // Input message
        Container(
          padding: EdgeInsets.fromLTRB(12, 8, 12, MediaQuery.of(context).padding.bottom + 8),
          decoration: const BoxDecoration(color: const Color(0xFF0E0E18), border: Border(top: BorderSide(color: const Color(0xFF1e1e2e)))),
          child: Row(children: [
            GestureDetector(
              onTap: _sending ? null : _pickAndSendVoice,
              child: Container(width: 38, height: 38,
                decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(10)),
                child: Icon(Icons.mic_rounded, color: ZovaColors.accent, size: 22)),
            ),
            const SizedBox(width: 8),
            Expanded(child: TextField(
              controller: _msgCtrl,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              maxLines: null, keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                hintText: 'Message...',
                hintStyle: TextStyle(color: ZovaColors.text3Dark),
                filled: true, fillColor: const Color(0xFF131320),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              onChanged: (_) => setState(() {}),
            )),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _msgCtrl.text.trim().isEmpty ? null : _send,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 42, height: 42,
                decoration: BoxDecoration(
                  gradient: _msgCtrl.text.trim().isNotEmpty ? ZovaColors.gradientPrimary : null,
                  color: _msgCtrl.text.trim().isEmpty ? const Color(0xFF131320) : null,
                  shape: BoxShape.circle,
                ),
                child: _sending
                  ? const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)))
                  : Icon(Icons.send_rounded,
                      color: _msgCtrl.text.trim().isNotEmpty ? Colors.white : ZovaColors.text3Dark,
                      size: 20),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  bool _isDifferentDay(String? prev, String? curr) {
    if (prev == null || curr == null) return false;
    try {
      final d1 = DateTime.parse(prev);
      final d2 = DateTime.parse(curr);
      return d1.day != d2.day || d1.month != d2.month;
    } catch (_) { return false; }
  }

  String _formatTime(String iso) {
    if (iso.isEmpty) return '';
    try {
      final date = DateTime.parse(iso).toLocal();
      return '${date.hour.toString().padLeft(2,'0')}:${date.minute.toString().padLeft(2,'0')}';
    } catch (_) { return ''; }
  }

  String _formatDate(String iso) {
    if (iso.isEmpty) return '';
    try {
      final date = DateTime.parse(iso).toLocal();
      final now  = DateTime.now();
      if (date.day == now.day && date.month == now.month) return 'Aujourd\'hui';
      if (date.day == now.day - 1) return 'Hier';
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) { return ''; }
  }
}
