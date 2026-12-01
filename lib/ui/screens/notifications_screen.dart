import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final appState = Provider.of<AppState>(context, listen: false);
      appState.loadNotifications();
      // Auto-refresh every 20 seconds while this screen is open
      _pollTimer = Timer.periodic(const Duration(seconds: 20), (_) {
        if (mounted) {
          appState.loadNotifications();
        }
      });
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  // ---------- Helpers ----------

  /// Parse a backend ISO timestamp (assumed UTC if no timezone info).
  DateTime _parseBackendTime(String iso) {
    if (iso.isEmpty) return DateTime.now();
    final hasTz = RegExp(r'(Z|[+-]\d{2}:?\d{2})$').hasMatch(iso);
    try {
      return DateTime.parse(hasTz ? iso : '${iso}Z').toLocal();
    } catch (_) {
      return DateTime.now();
    }
  }

  String _timeAgo(String iso) {
    final date = _parseBackendTime(iso);
    final diff = DateTime.now().difference(date);
    if (diff.inSeconds < 10) return 'just now';
    if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) {
      return '${diff.inHours} hour${diff.inHours == 1 ? '' : 's'} ago';
    }
    if (diff.inDays < 7) {
      return '${diff.inDays} day${diff.inDays == 1 ? '' : 's'} ago';
    }
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'new_job':
        return Icons.work_rounded;
      case 'new_application':
        return Icons.assignment_rounded;
      case 'application_status':
        return Icons.check_circle_rounded;
      case 'new_signup':
        return Icons.person_add_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  Color _bgForType(String type) {
    switch (type) {
      case 'new_job':
        return AppColors.recruitBlue;
      case 'new_application':
        return AppColors.tealBg;
      case 'application_status':
        return AppColors.orangeBg;
      case 'new_signup':
        return const Color(0xFFE4F6F3);
      default:
        return AppColors.draftGrey;
    }
  }

  Color _fgForType(String type) {
    switch (type) {
      case 'new_job':
        return AppColors.primary;
      case 'new_application':
        return AppColors.teal;
      case 'application_status':
        return AppColors.orange;
      case 'new_signup':
        return const Color(0xFF17A567);
      default:
        return AppColors.muted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final notifications = appState.notifications;
    final isLoading = appState.notificationsLoading;
    final error = appState.notificationsError;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.text),
          onPressed: () => appState.goBack(),
        ),
        title: Row(
          children: [
            const Text(
              'Notifications',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            if (appState.unreadNotificationsCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.orange,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${appState.unreadNotificationsCount}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (appState.unreadNotificationsCount > 0)
            TextButton(
              onPressed: () => appState.markAllNotificationsRead(),
              child: const Text(
                'Mark all read',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => appState.loadNotifications(),
          child: _buildBody(
            context,
            appState,
            notifications,
            isLoading,
            error,
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppState appState,
    List<Map<String, dynamic>> notifications,
    bool isLoading,
    String? error,
  ) {
    // Initial loading
    if (isLoading && notifications.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    // Error
    if (error != null && notifications.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 100),
          Center(
            child: Column(
              children: [
                const Icon(Icons.error_outline_rounded,
                    color: AppColors.muted, size: 40),
                const SizedBox(height: 12),
                Text(
                  error,
                  style: const TextStyle(color: AppColors.muted),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => appState.loadNotifications(),
                  child: const Text(
                    'Retry',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    // Empty
    if (notifications.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 120),
          Center(
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.muted,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'No notifications yet',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Notifications appear here as activity happens.',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      );
    }

    // List
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: notifications.length,
      separatorBuilder: (context, index) =>
          const Divider(height: 1, color: AppColors.border),
      itemBuilder: (context, index) {
        final n = notifications[index];
        final isUnread = n['is_read'] != true;
        final type = (n['type'] ?? 'system').toString();
        final title = (n['title'] ?? '').toString();
        final body = (n['body'] ?? '').toString();
        final createdAt = (n['created_at'] ?? '').toString();

        return InkWell(
          onTap: () {
            if (isUnread) {
              appState.markNotificationRead(n['id'].toString());
            }
          },
          child: Container(
            color: isUnread ? const Color(0xFFF7F8FE) : Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _bgForType(type),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    _iconForType(type),
                    size: 18,
                    color: _fgForType(type),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: isUnread
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                          if (isUnread)
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(left: 6),
                              decoration: const BoxDecoration(
                                color: AppColors.orange,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      if (body.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          body,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.muted,
                            height: 1.35,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        _timeAgo(createdAt),
                        style: const TextStyle(
                          fontSize: 9.5,
                          color: AppColors.faint,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
                // Delete button
                IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: AppColors.faint,
                  ),
                  onPressed: () => appState.deleteNotification(
                    n['id'].toString(),
                  ),
                  tooltip: 'Delete',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}