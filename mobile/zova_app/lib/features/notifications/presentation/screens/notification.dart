import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:zova_app/core/api/zova_api.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/auth_provider.dart';

final notificationsProvider = FutureProvider.family<List<NotificationItem>, String>((ref, userId) async {
  final api = ref.read(zovaApiProvider);
 final data = await api.getNotifications();
  return data.map((e) => NotificationItem.fromJson(e)).toList();
});

// Provider pour marquer comme lu
final markReadProvider = Provider((ref) {
  return FutureProvider.family<void, String>((ref, notificationId) async {
    final api = ref.read(zovaApiProvider);
    await api.markNotificationRead(notificationId);
  });
});

class NotificationItem {
  final String id;
  final String type;
  final String title;
  final String message;
  final String? imageUrl;
  final String? actionUrl;
  final DateTime createdAt;
  final bool isRead;
  final Map<String, dynamic>? metadata;

  NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    this.imageUrl,
    this.actionUrl,
    required this.createdAt,
    required this.isRead,
    this.metadata,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) => NotificationItem(
    id: json['id'] as String,
    type: json['type'] as String,
    title: json['title'] as String,
    message: json['message'] as String,
    imageUrl: json['image_url'] as String?,
    actionUrl: json['action_url'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String),
    isRead: json['is_read'] as bool? ?? false,
    metadata: json['metadata'] as Map<String, dynamic>?,
  );

  IconData get icon {
    switch (type) {
      case 'like': return Icons.favorite_rounded;
      case 'comment': return Icons.comment_rounded;
      case 'follow': return Icons.person_add_rounded;
      case 'mention': return Icons.alternate_email_rounded;
      case 'live': return Icons.videocam_rounded;
      case 'gift': return Icons.card_giftcard_rounded;
      case 'order': return Icons.shopping_bag_rounded;
      case 'system': return Icons.info_rounded;
      default: return Icons.notifications_rounded;
    }
  }

  Color get color {
    switch (type) {
      case 'like': return Colors.red;
      case 'comment': return Colors.blue;
      case 'follow': return Colors.green;
      case 'mention': return Colors.purple;
      case 'live': return Colors.orange;
      case 'gift': return Colors.pink;
      case 'order': return Colors.teal;
      case 'system': return Colors.grey;
      default: return ZovaColors.primary;
    }
  }
}

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider);
    if (user == null) {
      return const Scaffold(
        backgroundColor: ZovaColors.bg1,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final notificationsAsync = ref.watch(notificationsProvider(user.id));

    return Scaffold(
      backgroundColor: ZovaColors.bg1,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: _Header(userId: user.id),
            ),
            notificationsAsync.when(
              loading: () => const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, stack) => SliverFillRemaining(
                child: _ErrorState(
                  error: err,
                  onRetry: () => ref.invalidate(notificationsProvider(user.id)),
                ),
              ),
              data: (notifications) {
                if (notifications.isEmpty) {
                  return const SliverFillRemaining(
                    child: _EmptyState(),
                  );
                }

                final grouped = _groupByDate(notifications);
                
                return SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final entry = grouped.entries.elementAt(index);
                      return _NotificationGroup(
                        date: entry.key,
                        notifications: entry.value,
                        onTap: (notification) => _handleNotificationTap(context, ref, notification),
                      );
                    },
                    childCount: grouped.length,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Map<String, List<NotificationItem>> _groupByDate(List<NotificationItem> notifications) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final grouped = <String, List<NotificationItem>>{};

    for (final n in notifications) {
      final nDate = DateTime(n.createdAt.year, n.createdAt.month, n.createdAt.day);
      
      String key;
      if (nDate == today) {
        key = 'Aujourd\'hui';
      } else if (nDate == yesterday) {
        key = 'Hier';
      } else if (now.difference(nDate).inDays < 7) {
        key = DateFormat('EEEE', 'fr_FR').format(n.createdAt);
      } else {
        key = DateFormat('d MMMM', 'fr_FR').format(n.createdAt);
      }

      grouped.putIfAbsent(key, () => []).add(n);
    }

    return grouped;
  }

  void _handleNotificationTap(BuildContext context, WidgetRef ref, NotificationItem notification) {
    if (!notification.isRead) {
      ref.read(markReadProvider);
    }

    if (notification.actionUrl != null) {
      context.push(notification.actionUrl!);
    } else {
      switch (notification.type) {
        case 'like':
        case 'comment':
          context.push('/feed');
          break;
        case 'follow':
          final userId = notification.metadata?['user_id'];
          if (userId != null) context.push('/profile/$userId');
          break;
        case 'live':
          final liveId = notification.metadata?['live_id'];
          if (liveId != null) context.push('/live/$liveId');
          break;
        case 'order':
          context.push('/commerce/orders');
          break;
        case 'gift':
          context.push('/wallet');
          break;
      }
    }
  }
}

class _Header extends ConsumerWidget {
  final String userId;

  const _Header({required this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsProvider(userId));
    
    final unreadCount = notificationsAsync.when(
      data: (list) => list.where((n) => !n.isRead).length,
      loading: () => 0,
      error: (_, __) => 0,
    );

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ZovaColors.primary.withOpacity(0.15),
            ZovaColors.secondary.withOpacity(0.15),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: ZovaColors.primary.withOpacity(0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: ZovaColors.primary.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Notifications',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'Syne',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    unreadCount > 0 
                      ? '$unreadCount non lue${unreadCount > 1 ? 's' : ''}'
                      : 'Tout est à jour',
                    style: TextStyle(
                      color: ZovaColors.text2Dark,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              if (unreadCount > 0)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ZovaColors.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: ZovaColors.primary.withOpacity(0.4),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: Text(
                    unreadCount.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _FilterChip(label: 'Tout', isActive: true, onTap: () {}),
              const SizedBox(width: 8),
              _FilterChip(label: 'Likes', isActive: false, onTap: () {}),
              const SizedBox(width: 8),
              _FilterChip(label: 'Système', isActive: false, onTap: () {}),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? ZovaColors.primary : ZovaColors.bg2,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? ZovaColors.primary : ZovaColors.bg4,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.white : ZovaColors.text2Dark,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _NotificationGroup extends StatelessWidget {
  final String date;
  final List<NotificationItem> notifications;
  final Function(NotificationItem) onTap;

  const _NotificationGroup({
    required this.date,
    required this.notifications,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, bottom: 12, top: 8),
            child: Text(
              date.toUpperCase(),
              style: TextStyle(
                color: ZovaColors.text3Dark,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
          ),
          ...notifications.map((n) => _NotificationCard(
            notification: n,
            onTap: () => onTap(n),
          )),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatefulWidget {
  final NotificationItem notification;
  final VoidCallback onTap;

  const _NotificationCard({
    required this.notification,
    required this.onTap,
  });

  @override
  State<_NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends State<_NotificationCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1, end: 0.98).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.notification;

    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) => Transform.scale(
          scale: _scaleAnimation.value,
          child: child,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: n.isRead ? ZovaColors.bg2 : ZovaColors.primary.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: n.isRead ? ZovaColors.bg4 : ZovaColors.primary.withOpacity(0.2),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _AnimatedIcon(
                icon: n.icon,
                color: n.color,
                isRead: n.isRead,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      n.title,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      n.message,
                      style: TextStyle(
                        color: ZovaColors.text2Dark,
                        fontSize: 13,
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatTime(n.createdAt),
                      style: TextStyle(
                        color: ZovaColors.text3Dark,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              if (n.imageUrl != null) ...[
                const SizedBox(width: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    n.imageUrl!,
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 48,
                      height: 48,
                      color: ZovaColors.bg3,
                      child: Icon(Icons.person, color: ZovaColors.text3Dark),
                    ),
                  ),
                ),
              ],
              if (!n.isRead)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(left: 8, top: 4),
                  decoration: BoxDecoration(
                    color: ZovaColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return 'À l\'instant';
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours}h';
    return DateFormat('HH:mm', 'fr_FR').format(date);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class _AnimatedIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final bool isRead;

  const _AnimatedIcon({
    required this.icon,
    required this.color,
    required this.isRead,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: isRead ? ZovaColors.bg3 : color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        icon,
        color: isRead ? ZovaColors.text2Dark : color,
        size: 22,
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: ZovaColors.bg2,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.notifications_off_outlined,
            size: 48,
            color: ZovaColors.text3Dark,
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Aucune notification',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Vous serez notifié des likes, commentaires\net nouveaux abonnements',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: ZovaColors.text2Dark,
            fontSize: 14,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const _ErrorState({
    required this.error,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.error_outline,
          color: ZovaColors.error,
          size: 48,
        ),
        const SizedBox(height: 16),
        const Text(
          'Erreur de chargement',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          error.toString(),
          style: TextStyle(
            color: ZovaColors.text2Dark,
            fontSize: 12,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        ElevatedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Réessayer'),
          style: ElevatedButton.styleFrom(
            backgroundColor: ZovaColors.primary,
            foregroundColor: Colors.white,
          ),
        ),
      ],
    );
  }
}