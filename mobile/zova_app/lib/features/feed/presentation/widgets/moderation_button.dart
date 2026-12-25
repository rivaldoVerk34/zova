import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';
import '../../../../core/services/video_optimizer_service.dart';

const _reasons = <String, String>{
  'spam': 'Spam',
  'hate_speech': 'Discours haineux',
  'violence': 'Violence',
  'nudity': 'Nudité',
  'misinformation': 'Fausse information',
  'copyright': 'Droits d’auteur',
  'other': 'Autre',
};

class ModerationButton extends ConsumerWidget {
  final Map<String, dynamic> video;
  const ModerationButton({super.key, required this.video});

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
        tooltip: 'Signaler ou bloquer',
        icon: const Icon(Icons.more_horiz_rounded, color: Colors.white, size: 28),
        onPressed: () => _open(context, ref),
      );

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final creator = video['creator'];
    final creatorId = video['creator_id'] ?? (creator is Map ? creator['id'] : null);
    final api = ref.read(zovaApiProvider);
    final messenger = ScaffoldMessenger.of(context);
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          for (final r in _reasons.entries)
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: Text('Signaler : ${r.value}'),
              onTap: () => Navigator.pop(ctx, r.key),
            ),
          if (creatorId != null)
            ListTile(
              leading: const Icon(Icons.block),
              title: const Text('Bloquer ce compte'),
              onTap: () => Navigator.pop(ctx, '__block'),
            ),
        ]),
      ),
    );
    if (choice == null) return;
    try {
      if (choice == '__block') {
        await api.post('/social/block/$creatorId', data: {});
      } else {
        await api.post('/reports', data: {'contentType': 'video', 'contentId': video['id'], 'reason': choice});
      }
      messenger.showSnackBar(SnackBar(content: Text(choice == '__block' ? 'Compte bloqué' : 'Signalement envoyé')));
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('Échec, réessayez')));
    }
  }
}
