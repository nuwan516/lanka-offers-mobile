import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/semantics/offer_semantics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/bank_offer.dart';
import '../../../domain/entities/discount.dart';
import '../../../domain/entities/validity_period.dart';

/// Localized, semantics-correct text for the parts of an offer that screens
/// must word identically. All rules live in [OfferSemantics].
class OfferPresentation {
  OfferPresentation._();

  /// "Up to 30% off" only when the bank says so, otherwise "30% off". Without a
  /// discount, the longest 0% instalment plan. Other wording is shown verbatim. Null when the offer
  /// states no benefit at all (callers decide whether to show a placeholder).
  static String? benefit(AppLocalizations l10n, BankOffer offer) {
    final d = offer.discount;
    final stated = d == null ? null : discountText(l10n, d);
    if (stated != null) return stated;
    final months = OfferSemantics.zeroInterestMonths(offer);
    if (months.isNotEmpty) {
      return l10n.format(
        months.length > 1 ? 'zeroInstallmentsUpTo' : 'zeroInstallments',
        {'months': months.last},
      );
    }
    final plans = offer.installmentPlans;
    if (plans != null && plans.isNotEmpty) return plans.first.description;
    return null;
  }

  static String? discountText(AppLocalizations l10n, Discount d) {
    final percent = OfferSemantics.percentLabel(d);
    if (percent != null) {
      return l10n.format(d.isUpTo ? 'discountUpTo' : 'discountFixed', {
        'value': percent,
      });
    }
    return d.description.isEmpty ? null : d.description;
  }

  /// "0% installments: 3, 6, 12 months", or null when the bank states none.
  static String? zeroMonths(AppLocalizations l10n, BankOffer offer) {
    final months = OfferSemantics.zeroInterestMonths(offer);
    if (months.isEmpty) return null;
    return l10n.format('zeroMonths', {'months': months.join(', ')});
  }

  static String? lkr(num? amount) =>
      amount == null || amount <= 0
          ? null
          : 'LKR ${NumberFormat('#,##0', 'en_US').format(amount)}';

  static String distance(double km) =>
      km < 1 ? '${(km * 1000).round()} m' : '${km.toStringAsFixed(1)} km';

  static String formatDate(DateTime date, Locale locale) => DateFormat.yMMMd(
    locale.languageCode,
  ).format(OfferSemantics.colomboDate(date));

  /// Natural localized label for Sri Lankan bank promotion categories.
  static String category(AppLocalizations l10n, String raw) {
    final lang = l10n.locale.languageCode;
    final key = raw.trim().toLowerCase();
    if (key.contains('din') || key.contains('food') || key.contains('restaur')) {
      if (lang == 'si') return 'ආපනශාලා';
      if (lang == 'ta') return 'உணவகம்';
      return 'Dining';
    }
    if (key.contains('super') || key.contains('grocer')) {
      if (lang == 'si') return 'සුපිරි වෙළඳසැල්';
      if (lang == 'ta') return 'பல்பொருள் அங்காடி';
      return 'Supermarket';
    }
    if (key.contains('shop') || key.contains('cloth') || key.contains('retail')) {
      if (lang == 'si') return 'සාප්පු සවාරි';
      if (lang == 'ta') return 'ஷாப்பிங்';
      return 'Shopping';
    }
    if (key.contains('trav') || key.contains('hotel') || key.contains('leis')) {
      if (lang == 'si') return 'සංචාරක සහ හෝටල්';
      if (lang == 'ta') return 'பயணம் மற்றும் விடுதிகள்';
      return 'Travel & Hotels';
    }
    if (key.contains('health') || key.contains('medic') || key.contains('hosp')) {
      if (lang == 'si') return 'සෞඛ්‍ය සේවා';
      if (lang == 'ta') return 'சுகாதாரம்';
      return 'Healthcare';
    }
    if (key.contains('elect') || key.contains('tech') || key.contains('appliance')) {
      if (lang == 'si') return 'ඉලෙක්ට්‍රොනික';
      if (lang == 'ta') return 'மின்னணுவியல்';
      return 'Electronics';
    }
    if (key.contains('install') || key.contains('easy payment')) {
      if (lang == 'si') return 'වාරික';
      if (lang == 'ta') return 'தவணைகள்';
      return 'Installments';
    }
    if (key.contains('auto')) {
      if (lang == 'si') return 'මෝටර් රථ සේවා';
      if (lang == 'ta') return 'வாகன பராமரிப்பு';
      return 'Autocare';
    }
    return raw;
  }

  /// Expiry wording and its tone, from the Sri Lanka calendar day.
  static ValidityLabel validity(
    AppLocalizations l10n,
    ValidityPeriod validity, {
    DateTime? now,
  }) {
    if (validity.hasNoConfiguredExpiry) {
      return ValidityLabel(l10n.text('noExpiryDate'), ValidityTone.neutral);
    }
    if (OfferSemantics.isExpired(validity, now: now)) {
      return ValidityLabel(l10n.text('offerExpired'), ValidityTone.expired);
    }
    final days = OfferSemantics.daysLeft(validity, now: now)!;
    if (days == 0) {
      return ValidityLabel(l10n.text('offerLastDay'), ValidityTone.soon);
    }
    final date = l10n.format('validUntilDate', {
      'date': formatDate(validity.validUntil, l10n.locale),
    });
    if (days <= 7) {
      return ValidityLabel(
        '$date · ${l10n.format('offerDaysLeft', {'days': days})}',
        ValidityTone.soon,
      );
    }
    return ValidityLabel(date, ValidityTone.neutral);
  }
}

enum ValidityTone { neutral, soon, expired }

class ValidityLabel {
  final String text;
  final ValidityTone tone;

  const ValidityLabel(this.text, this.tone);

  Color color(bool isDark) => switch (tone) {
    ValidityTone.expired => isDark ? const Color(0xFFF2B8B5) : AppColors.error,
    ValidityTone.soon => isDark ? const Color(0xFFF5C27A) : AppColors.warning,
    ValidityTone.neutral =>
      isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
  };
}

final RegExp _trailingCountry = RegExp(
  r',?\s*sri lanka\s*$',
  caseSensitive: false,
);

/// Short location wording for cards. Never implies a pin the data does not
/// support: online and island-wide are named as such, an area-only location is
/// labelled as an area, and a branch is named only when the source gave an
/// address.
String? offerLocationLabel(AppLocalizations l10n, BankOffer offer) {
  final precision = offer.locationPrecision?.trim().toUpperCase();
  if (precision == 'ONLINE' || offer.locationScope == 'ONLINE') {
    return l10n.text('scopeOnline');
  }
  if (precision == 'NATIONWIDE' || offer.locationScope == 'NATIONWIDE') {
    return l10n.text('scopeNationwide');
  }
  if (offer.locationScope == 'UNRESOLVED' && precision == null) {
    return null;
  }

  final confirmed = OfferSemantics.confirmedBranches(offer);
  if (offer.locations.isNotEmpty && confirmed.isEmpty) {
    final first = offer.locations.first;
    final area =
        (first.address.isNotEmpty ? first.address : first.name)
            .replaceFirst(_trailingCountry, '')
            .trim();
    if (area.isNotEmpty) {
      return l10n.format('locationAreaOnly', {'area': area});
    }
    final merchantArea = _shortMerchantPlace(offer.merchantLocation);
    if (merchantArea != null) {
      return l10n.format('locationAreaOnly', {'area': merchantArea});
    }
  }

  final first = confirmed.isNotEmpty ? confirmed.first : null;
  final place =
      first == null
          ? null
          : (first.city.isNotEmpty
              ? first.city
              : first.district.isNotEmpty
              ? first.district
              : first.name.isNotEmpty
              ? first.name
              : first.address.isNotEmpty
              ? first.address.split(',').first.trim()
              : null);
  final text =
      (place != null && place.isNotEmpty)
          ? place
          : _shortMerchantPlace(offer.merchantLocation);
  if (text == null || text.isEmpty) {
    return offer.locationScope == 'SELECTED_OUTLETS'
        ? l10n.text('detailScopeSelected')
        : null;
  }
  return confirmed.length > 1 ? '$text +${confirmed.length - 1}' : text;
}

String? _shortMerchantPlace(String? merchantLocation) {
  if (merchantLocation == null) return null;
  final cleaned = merchantLocation.trim();
  if (cleaned.isEmpty) return null;
  if (cleaned.length >= 100 &&
      RegExp(
        r'terms\s*(and|&)\s*conditions|installment\s+plan|promotional\s+period|card\s+member',
        caseSensitive: false,
      ).hasMatch(cleaned)) {
    return null;
  }
  // For a single street address like "No 49/16, Iceland Building, Galle Road, Colombo 03",
  // show the locality/city segment on compact cards instead of the street number ("No 49/16").
  final isStreetAddress =
      RegExp(r'^(?:no\.?\s*\d|#\s*\d|\d+[a-z]?[\s/,-])', caseSensitive: false)
          .hasMatch(cleaned) ||
      RegExp(
        r'\b(?:road|rd|street|st|avenue|ave|lane|ln|mawatha|building|plaza|floor|level|tower)\b',
        caseSensitive: false,
      ).hasMatch(cleaned);
  if (isStreetAddress) {
    final addrParts =
        cleaned
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty && !RegExp(r'^sri\s+lanka$', caseSensitive: false).hasMatch(s))
            .toList();
    if (addrParts.length > 1) return addrParts.last;
    if (addrParts.isNotEmpty) return addrParts.first;
  }
  return cleaned.split(RegExp(r'[,;\n|]')).first.trim();
}
