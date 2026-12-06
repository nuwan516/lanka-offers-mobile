import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/datasources/remote/engagement_datasource.dart';
import '../../domain/entities/consumer_banner.dart';
import '../constants/storage_keys.dart';

/// Local-only cooldown for submit-offer / announcement sheets (no accounts).
class EngagementPromptService {
  EngagementPromptService(this._preferences, this._api);

  final SharedPreferences _preferences;
  final EngagementDataSource _api;

  Future<List<ConsumerBanner>> loadHomeBanners() =>
      _api.fetchBanners(placement: 'homepage-hero');

  Future<List<ConsumerBanner>> loadDrawerBanners() =>
      _api.fetchBanners(placement: 'mobile-drawer');

  Future<SiteEffect> loadSiteEffect() => _api.fetchSiteEffects();

  /// Returns a prompt only when the server says show and local cooldown allows.
  Future<SubmitOfferPrompt?> loadPromptIfDue() async {
    final prompt = await _api.fetchSubmitOfferPrompt();
    if (prompt == null || !prompt.show) return null;
    if (!_cooldownAllows(prompt.cooldownDays)) return null;
    return prompt;
  }

  Future<void> markPromptShown({int? cooldownDays}) async {
    final days = cooldownDays ?? 14;
    final until = DateTime.now().add(Duration(days: days));
    await _preferences.setString(
      StorageKeys.submitOfferPromptCooldownUntil,
      until.toIso8601String(),
    );
  }

  Future<void> openCta(String? url) async {
    if (url == null || url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  bool _cooldownAllows(int? cooldownDays) {
    final raw = _preferences.getString(
      StorageKeys.submitOfferPromptCooldownUntil,
    );
    if (raw == null) return true;
    final until = DateTime.tryParse(raw);
    if (until == null) return true;
    if (DateTime.now().isAfter(until)) return true;
    // Honour stored cooldown even if server omits days.
    if (cooldownDays != null && cooldownDays <= 0) return true;
    return false;
  }
}
