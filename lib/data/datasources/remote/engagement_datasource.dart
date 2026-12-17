import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../domain/entities/consumer_banner.dart';

/// Fetches public consumer engagement payloads (banners + submit-offer prompt).
///
/// Uses [ENGAGEMENT_API_URL] when set; otherwise the same host as offers
/// (`API_URL` / production). Soft-fails to empty so Stage 1 stays quiet when
/// endpoints are missing or proxied later through `backend-api`.
class EngagementDataSource {
  EngagementDataSource();

  static const String _prodOffersUrl = 'https://api.lanka-offers.me';

  String get _base {
    const engagement = String.fromEnvironment('ENGAGEMENT_API_URL');
    if (engagement.isNotEmpty) return engagement;
    const api = String.fromEnvironment('API_URL');
    if (api.isNotEmpty) return api;
    return _prodOffersUrl;
  }

  Future<List<ConsumerBanner>> fetchBanners({
    String placement = 'homepage-hero',
    double? lat,
    double? lng,
  }) async {
    try {
      final params = <String, String>{'placement': placement};
      if (lat != null && lng != null) {
        params['lat'] = lat.toString();
        params['lng'] = lng.toString();
      }
      final uri = Uri.parse('$_base/api/banners/active').replace(
        queryParameters: params,
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return const [];
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final raw = body['items'] as List<dynamic>? ?? const [];
      final items =
          raw
              .whereType<Map<String, dynamic>>()
              .map(ConsumerBanner.fromJson)
              .where(
                (b) =>
                    b.id.isNotEmpty &&
                    (b.title.isNotEmpty ||
                        ((b.isFeaturedOffers || b.isMixed) && b.offers.isNotEmpty)),
              )
              .toList()
            ..sort((a, b) => a.priority.compareTo(b.priority));
      return items;
    } catch (_) {
      return const [];
    }
  }

  Future<SubmitOfferPrompt?> fetchSubmitOfferPrompt() async {
    try {
      final uri = Uri.parse('$_base/api/submit-offer-prompt');
      final response = await http.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      return SubmitOfferPrompt.fromJson(body);
    } catch (_) {
      return null;
    }
  }

  /// Anonymous in-app feedback answers (vote drawer). Soft-fails false on error.
  Future<bool> submitFeedback({
    required Map<String, String> answers,
    String source = 'mobile',
    String? locale,
  }) async {
    try {
      final uri = Uri.parse('$_base/api/feedback');
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'answers': answers,
              'source': source,
              if (locale != null && locale.isNotEmpty) 'locale': locale,
            }),
          )
          .timeout(const Duration(seconds: 10));
      return response.statusCode == 201 || response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Soft-fails to [SiteEffect.hidden] when the endpoint is missing or offline.
  Future<SiteEffect> fetchSiteEffects() async {
    try {
      final uri = Uri.parse('$_base/api/site-effects');
      final response = await http.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return SiteEffect.hidden;
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      return SiteEffect.fromJson(body);
    } catch (_) {
      return SiteEffect.hidden;
    }
  }
}
