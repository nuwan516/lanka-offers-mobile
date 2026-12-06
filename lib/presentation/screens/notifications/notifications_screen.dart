import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/local_deals_alerts_store.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/datasources/remote/notifications_datasource.dart';
import '../../../domain/entities/local_notification.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<List<LocalNotification>> _future;

  LocalDealsAlertsStore get _store => getIt<LocalDealsAlertsStore>();

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<LocalNotification>> _load() async {
    await _store.maintain();
    try {
      final remote = await getIt<NotificationsDataSource>().fetchNotifications();
      await _store.mergeRemote(
        remote
            .map(
              (n) => (
                id: n.id,
                title: n.title,
                body: n.body,
                deepLink: n.deepLink,
                sentAt: n.sentAt,
              ),
            )
            .toList(),
      );
    } catch (_) {}
    return _store.listActive();
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  Future<void> _open(LocalNotification item) async {
    if (!item.read) await _store.markRead(item.id);
    final link = item.href;
    if (!mounted) return;
    if (link == null || link.isEmpty) {
      setState(() => _future = Future.value(_store.listActive()));
      return;
    }
    if (link.startsWith('/offer/')) {
      context.push(link);
    } else if (link.startsWith('/offers/')) {
      final id = link.split('/').last;
      context.push('/offer/$id');
    } else if (link.startsWith('/')) {
      context.go(link == '/' ? '/' : link);
    }
    setState(() => _future = Future.value(_store.listActive()));
  }

  Future<void> _dismiss(LocalNotification item) async {
    await _store.dismiss(item.id);
    setState(() => _future = Future.value(_store.listActive()));
  }

  Future<void> _markAll() async {
    await _store.markAllRead();
    setState(() => _future = Future.value(_store.listActive()));
  }

  Future<void> _clearAll(AppLocalizations l10n) async {
    final ok = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(l10n.text('clearAllAlerts')),
            content: Text(l10n.text('clearAllAlertsConfirm')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l10n.cancel),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l10n.text('clearAll')),
              ),
            ],
          ),
    );
    if (ok != true) return;
    await _store.dismissAll();
    setState(() => _future = Future.value(_store.listActive()));
  }

  String _typeLabel(AppLocalizations l10n, LocalNotificationType type) {
    switch (type) {
      case LocalNotificationType.dealAlert:
        return l10n.text('dealAlertType');
      case LocalNotificationType.nearby:
        return l10n.text('nearbyAlertType');
      case LocalNotificationType.system:
        return l10n.text('systemAlertType');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.text('dealsAlerts')),
        actions: [
          IconButton(
            tooltip: l10n.text('markAllRead'),
            icon: const Icon(Icons.done_all),
            onPressed: _markAll,
          ),
          IconButton(
            tooltip: l10n.text('clearAll'),
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _clearAll(l10n),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _refresh(),
          ),
        ],
      ),
      body: FutureBuilder<List<LocalNotification>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data ?? const [];
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.notifications_none,
                      size: 40,
                      color:
                          isDark
                              ? AppColors.dTextSecondary
                              : AppColors.lTextSecondary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.noNewNotifications,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.text('dealsAlertsEmptyHint'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color:
                            isDark
                                ? AppColors.dTextSecondary
                                : AppColors.lTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final n = items[i];
                return Dismissible(
                  key: ValueKey(n.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 16),
                    decoration: BoxDecoration(
                      color: AppColors.brandRed.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.delete_outline, color: AppColors.brandRed),
                  ),
                  onDismissed: (_) => _dismiss(n),
                  child: Material(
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
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        isDark
                                            ? AppColors.dBorder
                                            : AppColors.lBorder,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    _typeLabel(l10n, n.type),
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                if (!n.read)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: AppColors.brandRed,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: l10n.text('dismissAlert'),
                                  icon: const Icon(Icons.close, size: 18),
                                  onPressed: () => _dismiss(n),
                                ),
                              ],
                            ),
                            Text(
                              n.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(n.message, style: const TextStyle(height: 1.35)),
                            const SizedBox(height: 8),
                            Text(
                              n.createdAt.toLocal().toString().substring(0, 16),
                              style: TextStyle(
                                fontSize: 12,
                                color:
                                    isDark
                                        ? AppColors.dTextSecondary
                                        : AppColors.lTextSecondary,
                              ),
                            ),
                          ],
                        ),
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
