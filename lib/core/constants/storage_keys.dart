class StorageKeys {
  static const String savedOffers = 'saved_offers';
  static const String preferences = 'preferences';
  static const String recentSearches = 'recent_searches';
  static const String recentlyViewed = 'recently_viewed';
  static const String userLocation = 'user_location';
  static const String onboardingCompleted = 'onboarding_completed';
  static const String selectedCards = 'selected_cards';
  static const String selectedLanguage = 'selected_language';
  /// Persisted key kept as `phase_two_survey_state` for existing installs.
  static const String engagementSurveyState = 'phase_two_survey_state';
  static const String appOpenDays = 'app_open_days';
  static const String viewedOfferCount = 'viewed_offer_count';
  /// ISO timestamp until which the submit-offer sheet stays hidden.
  static const String submitOfferPromptCooldownUntil =
      'submit_offer_prompt_cooldown_until';
  /// Local-first Deals Alerts inbox (JSON: version + items).
  static const String localNotifications = 'lanka_offers_notifications_v1';
}
