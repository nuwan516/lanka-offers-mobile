import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/alerts_sync.dart';
import '../../../core/services/local_deals_alerts_store.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../domain/entities/local_notification.dart';
import '../../common/widgets/offer_presentation.dart';
import '../../common/widgets/state_views.dart';
import '../../routes/tab_navigation.dart';

enum AlertAge { today, week, earlier }

/// Which heading an alert sits under, by the phone's own calendar day.
AlertAge alertAge(DateTime at, DateTime now) {
  final local = at.toLocal();
  if (!local.isBefore(DateTime(now.year, now.month, now.day))) {
    return AlertAge.today;
  }
  return local.isBefore(DateTime(now.year, now.month, now.day - 6))
      ? AlertAge.earlier
      : AlertAge.week;
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  /// Null until the first load finishes.
  List<LocalNotification>? _items;
  bool _unreadOnly = false;

  LocalDealsAlertsStore get _store => getIt<LocalDealsAlertsStore>();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await _store.maintain();
    await syncRemoteAlerts();
    _show();
  }

  void _show() {
    if (mounted) setState(() => _items = _store.listActive());
  }

  Future<void> _open(LocalNotification item) async {
    await _store.markRead(item.id);
    _show();
    final link = item.href;
    if (!mounted || link == null || !link.startsWith('/')) return;
    if (link.startsWith('/offers/')) {
      context.push('/offer/${link.split('/').last}');
    } else if (link.startsWith('/offer/')) {
      context.push(link);
    } else {
      context.go(link);
    }
  }

  Future<void> _remove(List<LocalNotification> removed, String message) async {
    // Taken out at once: a swiped row must not be built again.
    setState(
      () => _items = _items?.where((n) => !removed.contains(n)).toList(),
    );
    for (final n in removed) {
      await _store.dismiss(n.id);
    }
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.text(message)),
          persist: false,
          action: SnackBarAction(
            label: l10n.text('undo'),
            onPressed: () async {
              await _store.restore(removed);
              _show();
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final items = _items;
    final unread = items?.where((n) => !n.read).length ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Flexible(
              child: Text(
                l10n.text('dealsAlerts'),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (unread > 0) ...[
              const SizedBox(width: 10),
              Text(
                l10n.format('alertsNew', {'count': unread}),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandRed,
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (items != null && items.isNotEmpty) ...[
            IconButton(
              tooltip: l10n.text('markAllRead'),
              icon: const Icon(Icons.done_all_rounded),
              onPressed:
                  unread == 0
                      ? null
                      : () async {
                        await _store.markAllRead();
                        _show();
                      },
            ),
            IconButton(
              tooltip: l10n.text('clearAll'),
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => _remove(items, 'alertsCleared'),
            ),
          ],
        ],
      ),
      body:
          items == null
              ? const Center(child: CircularProgressIndicator())
              : items.isEmpty
              ? Padding(
                padding: const EdgeInsets.all(Gap.lg),
                child: StateMessage(
                  icon: Icons.notifications_none_rounded,
                  title: l10n.noNewNotifications,
                  hint: l10n.text('dealsAlertsEmptyHint'),
                  actionLabel: l10n.text('segBrowse'),
                  onAction: () {
                    context.go('/');
                    TabNavigation.openExplore(const ExploreRequest());
                  },
                ),
              )
              : Column(
                children: [
                  _FilterTabs(
                    unreadOnly: _unreadOnly,
                    onChanged: (v) => setState(() => _unreadOnly = v),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _load,
                      child: _list(context, l10n, items),
                    ),
                  ),
                ],
              ),
    );
  }

  Widget _list(
    BuildContext context,
    AppLocalizations l10n,
    List<LocalNotification> items,
  ) {
    final now = DateTime.now();
    final shown = _unreadOnly ? items.where((n) => !n.read).toList() : items;
    if (shown.isEmpty) {
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 72),
            child: Column(
              spacing: 12,
              children: [
                const Icon(
                  Icons.done_all_rounded,
                  size: 36,
                  color: AppColors.brandRed,
                ),
                Text(
                  l10n.text('alertsAllRead'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
        ],
      );
    }
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        for (final (age, heading) in const [
          (AlertAge.today, 'alertsToday'),
          (AlertAge.week, 'alertsWeek'),
          (AlertAge.earlier, 'alertsEarlier'),
        ])
          if (shown.where((n) => alertAge(n.createdAt, now) == age).toList()
              case final group when group.isNotEmpty) ...[
            SliverToBoxAdapter(child: _GroupHeading(l10n.text(heading))),
            SliverList.separated(
              itemCount: group.length,
              separatorBuilder:
                  (_, __) =>
                      Divider(height: 1, color: Theme.of(context).dividerColor),
              itemBuilder:
                  (_, i) => _AlertRow(
                    key: ValueKey(group[i].id),
                    item: group[i],
                    now: now,
                    onOpen: () => _open(group[i]),
                    onRemove: () => _remove([group[i]], 'alertRemoved'),
                  ),
            ),
          ],
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

class _GroupHeading extends StatelessWidget {
  const _GroupHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      header: true,
      child: Container(
        width: double.infinity,
        color: isDark ? AppColors.dSurfaceHigh : AppColors.lSurfaceHigh,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(
          text,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// All / Unread, underlined like the app's other tabs.
class _FilterTabs extends StatelessWidget {
  const _FilterTabs({required this.unreadOnly, required this.onChanged});

  final bool unreadOnly;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          for (final (value, label) in const [
            (false, 'alertsAll'),
            (true, 'alertsUnread'),
          ])
            Semantics(
              button: true,
              selected: unreadOnly == value,
              child: InkWell(
                onTap: () => onChanged(value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  height: 46,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        width: 3,
                        color:
                            unreadOnly == value
                                ? AppColors.brandRed
                                : AppColors.brandRed.withValues(alpha: 0),
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      l10n.text(label),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color:
                            unreadOnly == value
                                ? null
                                : theme.textTheme.bodySmall?.color,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({
    super.key,
    required this.item,
    required this.now,
    required this.onOpen,
    required this.onRemove,
  });

  final LocalNotification item;
  final DateTime now;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  String _when(AppLocalizations l10n) {
    final at = item.createdAt.toLocal();
    final age = now.difference(at);
    if (age.inMinutes < 1) return l10n.text('timeJustNow');
    if (age.inMinutes < 60) {
      return l10n.format('timeMinutes', {'count': age.inMinutes});
    }
    if (age.inHours < 24) {
      return l10n.format('timeHours', {'count': age.inHours});
    }
    if (age.inDays == 1) return l10n.text('timeYesterday');
    if (age.inDays < 7) return l10n.format('timeDays', {'count': age.inDays});
    return OfferPresentation.formatDate(at, l10n.locale);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final (icon, label) = switch (item.type) {
      LocalNotificationType.dealAlert => (Icons.sell_outlined, 'dealAlertType'),
      LocalNotificationType.nearby => (
        Icons.location_on_outlined,
        'nearbyAlertType',
      ),
      LocalNotificationType.system => (
        Icons.info_outline_rounded,
        'systemAlertType',
      ),
    };
    final gold = item.type == LocalNotificationType.dealAlert;
    final typeIcon = Icon(
      icon,
      size: 22,
      color: gold ? AppColors.onYellow : AppColors.brandRed,
    );

    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: AppColors.brandRed,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) => onRemove(),
      child: Material(
        color: isDark ? AppColors.dSurface : AppColors.lSurface,
        child: InkWell(
          onTap: onOpen,
          child: Container(
            // Marks an unread alert.
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  width: 4,
                  color:
                      item.read
                          ? AppColors.brandRed.withValues(alpha: 0)
                          : AppColors.brandRed,
                ),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(12, 14, 4, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.md),
                  child: Container(
                    width: 56,
                    height: 56,
                    color:
                        gold
                            ? AppColors.brandYellow
                            : AppColors.brandRed.withValues(alpha: 0.12),
                    alignment: Alignment.center,
                    child:
                        item.imageUrl?.trim().isNotEmpty == true
                            ? CachedNetworkImage(
                              imageUrl: item.imageUrl!,
                              imageBuilder:
                                  (_, image) => ColoredBox(
                                    color: Colors.white,
                                    child: Image(
                                      image: image,
                                      width: 56,
                                      height: 56,
                                    ),
                                  ),
                              placeholder: (_, __) => typeIcon,
                              errorWidget: (_, __, ___) => typeIcon,
                            )
                            : typeIcon,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        semanticsLabel:
                            item.read
                                ? null
                                : '${l10n.text('alertsUnread')}: ${item.title}',
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.3,
                          fontWeight:
                              item.read ? FontWeight.w500 : FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.35,
                          color:
                              isDark
                                  ? AppColors.dTextSecondary
                                  : AppColors.lTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${l10n.text(label)} · ${_when(l10n)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.text('dismissAlert'),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: onRemove,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
