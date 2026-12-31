import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/local_notification.dart';
import '../constants/storage_keys.dart';

/// Local-first Deals Alerts (Stage 1 — no accounts). Mirrors web storage rules.
class LocalDealsAlertsStore {
  LocalDealsAlertsStore(this._prefs);

  final SharedPreferences _prefs;

  static const int maxStored = 50;
  static const Duration dismissedRetention = Duration(days: 30);

  List<LocalNotification> _readAll() {
    final raw = _prefs.getString(StorageKeys.localNotifications);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return [];
      final items = decoded['items'] as List<dynamic>? ?? const [];
      return items
          .whereType<Map<String, dynamic>>()
          .map(LocalNotification.fromJson)
          .where((n) => n.id.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeAll(List<LocalNotification> items) async {
    final pruned = prune(items);
    await _prefs.setString(
      StorageKeys.localNotifications,
      jsonEncode({
        'version': 1,
        'items': pruned.map((n) => n.toJson()).toList(),
      }),
    );
  }

  /// Drop old dismissed rows and hard-cap to [maxStored] newest.
  static List<LocalNotification> prune(
    List<LocalNotification> items, {
    DateTime? now,
  }) {
    final cutoff = (now ?? DateTime.now()).subtract(dismissedRetention);
    final kept =
        items.where((n) {
            if (!n.dismissed) return true;
            return !n.createdAt.isBefore(cutoff);
          }).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (kept.length <= maxStored) return kept;
    return kept.take(maxStored).toList();
  }

  Future<void> maintain() async {
    final all = _readAll();
    final pruned = prune(all);
    if (pruned.length != all.length) {
      await _writeAll(pruned);
    }
  }

  List<LocalNotification> listActive() {
    final items =
        _readAll().where((n) => !n.dismissed).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  int unreadCount() => listActive().where((n) => !n.read).length;

  Future<LocalNotification> createDealAlert({
    required String offerId,
    required String title,
    required String message,
  }) async {
    final id = 'deal_alert:$offerId';
    final all = _readAll().where((n) => n.id != id).toList();
    final item = LocalNotification(
      id: id,
      type: LocalNotificationType.dealAlert,
      title: title,
      message: message,
      offerId: offerId,
      href: '/offer/$offerId',
      createdAt: DateTime.now().toUtc(),
      read: false,
      dismissed: false,
      source: NotificationSource.local,
    );
    all.insert(0, item);
    await _writeAll(all);
    return item;
  }

  Future<void> markRead(String id) async {
    final all = _readAll();
    var changed = false;
    final next =
        all.map((n) {
          if (n.id != id || n.read) return n;
          changed = true;
          return n.copyWith(read: true);
        }).toList();
    if (changed) await _writeAll(next);
  }

  Future<void> markAllRead() async {
    final all = _readAll();
    var changed = false;
    final next =
        all.map((n) {
          if (n.dismissed || n.read) return n;
          changed = true;
          return n.copyWith(read: true);
        }).toList();
    if (changed) await _writeAll(next);
  }

  Future<void> dismiss(String id) async {
    final all = _readAll();
    var changed = false;
    final next =
        all.map((n) {
          if (n.id != id || n.dismissed) return n;
          changed = true;
          return n.copyWith(dismissed: true, read: true);
        }).toList();
    if (changed) await _writeAll(next);
  }

  Future<void> dismissAll() async {
    final all = _readAll();
    var changed = false;
    final next =
        all.map((n) {
          if (n.dismissed) return n;
          changed = true;
          return n.copyWith(dismissed: true, read: true);
        }).toList();
    if (changed) await _writeAll(next);
  }

  /// Undo a removal: puts the given alerts back exactly as they were.
  Future<void> restore(List<LocalNotification> previous) async {
    final ids = {for (final n in previous) n.id};
    // Added back rather than edited in place: a removed alert past its
    // retention is already gone.
    await _writeAll([
      ...previous,
      ..._readAll().where((n) => !ids.contains(n.id)),
    ]);
  }

  /// Merge remote push campaigns; preserve local read/dismiss by id.
  Future<void> mergeRemote(
    List<
      ({
        String id,
        String title,
        String body,
        String? imageUrl,
        String? deepLink,
        DateTime? sentAt,
      })
    >
    remote,
  ) async {
    if (remote.isEmpty) return;
    final all = _readAll();
    final byId = {for (final n in all) n.id: n};
    var changed = false;
    for (final r in remote) {
      final existing = byId[r.id];
      if (existing != null) {
        if ((existing.imageUrl == null || existing.imageUrl!.isEmpty) &&
            r.imageUrl != null &&
            r.imageUrl!.isNotEmpty) {
          final idx = all.indexWhere((n) => n.id == r.id);
          if (idx >= 0) {
            all[idx] = existing.copyWith(imageUrl: r.imageUrl);
            changed = true;
          }
        }
        continue;
      }
      // Removed alerts this old are no longer remembered, so an old campaign
      // would keep coming back.
      if (r.sentAt != null &&
          DateTime.now().difference(r.sentAt!) > dismissedRetention) {
        continue;
      }
      final offerMatch =
          r.deepLink != null
              ? RegExp(
                r'^/offers?/([^/?#]+)',
                caseSensitive: false,
              ).firstMatch(r.deepLink!.trim())
              : null;
      final offerId = offerMatch?.group(1);
      final normalizedHref =
          offerId != null ? '/offer/$offerId' : r.deepLink?.trim();

      final item = LocalNotification(
        id: r.id,
        type:
            offerId != null
                ? LocalNotificationType.dealAlert
                : LocalNotificationType.system,
        title: r.title,
        message: r.body,
        imageUrl: r.imageUrl,
        offerId: offerId,
        href: normalizedHref,
        createdAt: r.sentAt?.toUtc() ?? DateTime.now().toUtc(),
        read: false,
        dismissed: false,
        source: NotificationSource.remote,
      );
      all.insert(0, item);
      byId[item.id] = item;
      changed = true;
    }
    if (changed) await _writeAll(all);
  }
}
