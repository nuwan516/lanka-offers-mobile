import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/di/injection.dart';
import 'core/services/local_deals_alerts_store.dart';
import 'core/services/push_notification_service.dart';
import 'app.dart' show LankaOffersApp, appStateKey;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Configure dependencies
  await configureDependencies();
  await getIt<LocalDealsAlertsStore>().maintain();
  // Soft-init FCM (no-op when Firebase/google-services missing in local builds).
  await getIt<PushNotificationService>().init();

  runApp(LankaOffersApp(key: appStateKey));
}
