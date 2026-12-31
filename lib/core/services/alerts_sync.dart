import '../../data/datasources/remote/notifications_datasource.dart';
import '../di/injection.dart';
import 'local_deals_alerts_store.dart';

/// Adds alerts sent from the admin to the ones kept on this device. Being
/// offline leaves the device's list as it is.
Future<void> syncRemoteAlerts() async {
  try {
    final remote = await getIt<NotificationsDataSource>().fetchNotifications();
    await getIt<LocalDealsAlertsStore>().mergeRemote([
      for (final n in remote)
        (
          id: n.id,
          title: n.title,
          body: n.body,
          imageUrl: n.imageUrl,
          deepLink: n.deepLink,
          sentAt: n.sentAt,
        ),
    ]);
  } catch (_) {
    // Best effort.
  }
}
