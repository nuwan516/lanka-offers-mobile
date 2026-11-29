import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/datasources/remote/notifications_datasource.dart';
import '../../../domain/entities/push_notification.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<List<PushNotificationItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = getIt<NotificationsDataSource>().fetchNotifications();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = getIt<NotificationsDataSource>().fetchNotifications();
    });
    await _future;
  }

  Future<void> _open(PushNotificationItem item) async {
    if (!item.read) {
      await getIt<NotificationsDataSource>().markRead(item.id);
    }
    final link = item.deepLink;
    if (link == null || link.isEmpty || !mounted) {
      setState(() {});
      return;
    }
    if (link.startsWith('/offer/')) {
      context.push(link);
    } else if (link.startsWith('/')) {
      context.go(link == '/' ? '/' : link);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notifications),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _refresh(),
          ),
        ],
      ),
      body: FutureBuilder<List<PushNotificationItem>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data ?? const [];
          if (items.isEmpty) {
            return Center(child: Text(l10n.noNewNotifications));
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final n = items[i];
                return Material(
                  color:
                      n.read
                          ? (isDark ? AppColors.dSurface : AppColors.lSurface)
                          : AppColors.brandRed.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _open(n),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  n.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              if (!n.read)
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.brandRed,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(n.body, style: const TextStyle(height: 1.35)),
                          if (n.sentAt != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              n.sentAt!.toLocal().toString().substring(0, 16),
                              style: TextStyle(
                                fontSize: 12,
                                color:
                                    isDark
                                        ? AppColors.dTextSecondary
                                        : AppColors.lTextSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
