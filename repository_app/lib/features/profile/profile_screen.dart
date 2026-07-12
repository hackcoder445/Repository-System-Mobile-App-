import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:repository_app/core/models/models.dart';
import 'package:repository_app/core/services/api_service.dart';
import 'package:repository_app/core/theme/app_theme.dart';
import 'package:repository_app/features/auth/auth_provider.dart';
import 'package:repository_app/shared/widgets/common_widgets.dart';
import 'package:timeago/timeago.dart' as timeago;

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  List<NotificationModel> _notifications = [];
  int _unreadCount = 0;
  Map<String, dynamic>? _stats;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final api = ref.read(apiServiceProvider);
      final user = ref.read(authStateProvider).valueOrNull;
      final notifications = await api.getNotifications();
      final unread = await api.getUnreadNotificationCount();
      Map<String, dynamic>? stats;
      if (user?.isAdmin == true) {
        stats = await api.getAdminStats();
      }
      if (mounted) {
        setState(() {
          _notifications = notifications;
          _unreadCount = unread;
          _stats = stats;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).valueOrNull;

    if (user == null) return const LoadingView();

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                      child: Text(user.name[0].toUpperCase(), style: const TextStyle(fontSize: 28, color: AppColors.primary)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                          Text(user.email, style: const TextStyle(color: AppColors.textSecondary)),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(user.roleLabel ?? user.role, style: const TextStyle(fontSize: 12, color: AppColors.accent)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (user.isLecturer) ...[
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.rate_review, color: AppColors.primary),
                title: const Text('Review Queue'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/reviews'),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                tileColor: Colors.white,
              ),
            ],
            if (user.isAdmin && _stats != null) ...[
              const SizedBox(height: 16),
              const Text('Admin Dashboard', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Row(
                children: [
                  _statCard('Users', _stats!['users'].toString()),
                  _statCard('Items', _stats!['items'].toString()),
                  _statCard('Pending', _stats!['pending_reviews'].toString()),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Notifications${_unreadCount > 0 ? ' ($_unreadCount)' : ''}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                if (_unreadCount > 0)
                  TextButton(
                    onPressed: () async {
                      await ref.read(apiServiceProvider).markAllNotificationsRead();
                      _load();
                    },
                    child: const Text('Mark all read'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (_notifications.isEmpty)
              const Card(child: ListTile(title: Text('No notifications'), leading: Icon(Icons.notifications_none)))
            else
              ..._notifications.take(10).map((n) => Card(
                    child: ListTile(
                      leading: Icon(
                        n.isRead ? Icons.notifications_none : Icons.notifications_active,
                        color: n.isRead ? AppColors.textSecondary : AppColors.primary,
                      ),
                      title: Text(n.title, style: TextStyle(fontWeight: n.isRead ? FontWeight.normal : FontWeight.w600)),
                      subtitle: Text(n.body),
                      trailing: n.createdAt != null
                          ? Text(timeago.format(DateTime.parse(n.createdAt!), locale: 'en_short'), style: const TextStyle(fontSize: 11))
                          : null,
                    ),
                  )),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () async {
                await ref.read(authStateProvider.notifier).logout();
                if (context.mounted) context.go('/login');
              },
              icon: const Icon(Icons.logout, color: AppColors.error),
              label: const Text('Sign Out', style: TextStyle(color: AppColors.error)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String label, String value) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primary)),
              Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
