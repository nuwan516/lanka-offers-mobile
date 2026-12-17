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
  bool _unreadOnly = false;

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
                imageUrl: n.imageUrl,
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

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt.toLocal());
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return dt.toLocal().toString().substring(0, 10);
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
          final allItems = snap.data ?? const [];
          final unreadCount = allItems.where((n) => !n.read).length;
          final items =
              _unreadOnly
                  ? allItems.where((n) => !n.read).toList()
                  : allItems;

          if (allItems.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppColors.brandRed.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.notifications_none_rounded,
                        size: 32,
                        color: AppColors.brandRed,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.noNewNotifications,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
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

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: Text('All (${allItems.length})'),
                      selected: !_unreadOnly,
                      onSelected: (_) => setState(() => _unreadOnly = false),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text('Unread ($unreadCount)'),
                      selected: _unreadOnly,
                      onSelected: (_) => setState(() => _unreadOnly = true),
                    ),
                  ],
                ),
              ),
              Expanded(
                child:
                    items.isEmpty
                        ? Center(
                          child: Text(
                            'You are all caught up!',
                            style: TextStyle(
                              color:
                                  isDark
                                      ? AppColors.dTextSecondary
                                      : AppColors.lTextSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                        : RefreshIndicator(
                          onRefresh: _refresh,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                            itemCount: items.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, i) {
                              final n = items[i];
                              final isOfferLink =
                                  n.offerId != null ||
                                  (n.href?.startsWith('/offer') ?? false);
                              final hasImage =
                                  n.imageUrl != null &&
                                  n.imageUrl!.trim().isNotEmpty;

                              return Dismissible(
                                key: ValueKey(n.id),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 18),
                                  decoration: BoxDecoration(
                                    color: AppColors.brandRed.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: const Icon(
                                    Icons.delete_outline,
                                    color: AppColors.brandRed,
                                  ),
                                ),
                                onDismissed: (_) => _dismiss(n),
                                child: Material(
                                  color:
                                      n.read
                                          ? (isDark
                                              ? AppColors.dSurface
                                              : AppColors.lSurface)
                                          : AppColors.brandRed.withValues(alpha: 0.07),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                    side: BorderSide(
                                      color:
                                          n.read
                                              ? (isDark
                                                  ? AppColors.dBorder
                                                  : AppColors.lBorder)
                                              : AppColors.brandRed.withValues(alpha: 0.3),
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    onTap: () => _open(n),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        if (hasImage)
                                          SizedBox(
                                            height: 136,
                                            width: double.infinity,
                                            child: Image.network(
                                              n.imageUrl!,
                                              fit: BoxFit.cover,
                                              errorBuilder:
                                                  (_, __, ___) => const SizedBox.shrink(),
                                            ),
                                          ),
                                        Padding(
                                          padding: const EdgeInsets.all(14),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 9,
                                                          vertical: 3,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          isOfferLink
                                                              ? AppColors.brandRed
                                                                  .withValues(alpha: 0.14)
                                                              : (isDark
                                                                  ? AppColors.dBorder
                                                                  : AppColors.lBorder),
                                                      borderRadius:
                                                          BorderRadius.circular(999),
                                                    ),
                                                    child: Text(
                                                      isOfferLink
                                                          ? 'OFFER ALERT'
                                                          : _typeLabel(l10n, n.type)
                                                              .toUpperCase(),
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        fontWeight: FontWeight.w800,
                                                        color:
                                                            isOfferLink
                                                                ? AppColors.brandRed
                                                                : null,
                                                      ),
                                                    ),
                                                  ),
                                                  if (!n.read) ...[
                                                    const SizedBox(width: 8),
                                                    Container(
                                                      width: 8,
                                                      height: 8,
                                                      decoration: const BoxDecoration(
                                                        color: AppColors.brandRed,
                                                        shape: BoxShape.circle,
                                                      ),
                                                    ),
                                                  ],
                                                  const Spacer(),
                                                  Text(
                                                    _relativeTime(n.createdAt),
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      color:
                                                          isDark
                                                              ? AppColors.dTextSecondary
                                                              : AppColors.lTextSecondary,
                                                    ),
                                                  ),
                                                  IconButton(
                                                    visualDensity:
                                                        VisualDensity.compact,
                                                    tooltip: l10n.text('dismissAlert'),
                                                    icon: const Icon(
                                                      Icons.close,
                                                      size: 16,
                                                    ),
                                                    onPressed: () => _dismiss(n),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                n.title,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 15,
                                                  height: 1.3,
                                                ),
                                              ),
                                              const SizedBox(height: 5),
                                              Text(
                                                n.message,
                                                style: TextStyle(
                                                  height: 1.38,
                                                  fontSize: 13.5,
                                                  color:
                                                      isDark
                                                          ? AppColors.dTextSecondary
                                                          : AppColors.lTextSecondary,
                                                ),
                                              ),
                                              if (n.href != null &&
                                                  n.href!.isNotEmpty) ...[
                                                const SizedBox(height: 10),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 6,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.brandRed,
                                                    borderRadius:
                                                        BorderRadius.circular(999),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        isOfferLink
                                                            ? 'View Offer'
                                                            : 'Open',
                                                        style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 12,
                                                          fontWeight: FontWeight.w700,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      const Icon(
                                                        Icons.arrow_forward_rounded,
                                                        size: 14,
                                                        color: Colors.white,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
              ),
            ],
          );
        },
      ),
    );
  }
}
