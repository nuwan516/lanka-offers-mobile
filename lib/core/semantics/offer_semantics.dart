import '../../domain/entities/bank_offer.dart';
import '../../domain/entities/discount.dart';
import '../../domain/entities/installment_plan.dart';
import '../../domain/entities/location.dart';
import '../../domain/entities/validity_period.dart';

/// Single place for the financial wording rules shared by every screen.
///
/// Prefer additive API fields (`discount_qualifier`, `location_precision`) when
/// present. Otherwise fall back to bank wording / geo heuristics — never invent
/// "up to" or BRANCH precision without evidence.
class OfferSemantics {
  OfferSemantics._();

  /// "Up to 50%" / "up to Rs. 50%": the captured group is the percentage.
  static final RegExp _upToPercent = RegExp(
    r'\bup\s*to\s+(?:rs\.?\s*)?(\d+(?:\.\d+)?)\s*%',
    caseSensitive: false,
  );

  /// Sri Lanka has no daylight saving; UTC+05:30 all year.
  static const Duration colomboOffset = Duration(hours: 5, minutes: 30);

  // ── Discount ───────────────────────────────────────────────────────────

  /// True only when [evidence] (title/description) says "up to N%" for the
  /// same figure as [percent]. "Up to 12 months 0% installments" must not turn
  /// an unrelated plain discount into an "up to" discount.
  static bool isUpToPercent(double percent, String? evidence) {
    if (evidence == null || evidence.isEmpty) return false;
    return _upToPercent
        .allMatches(evidence)
        .any((m) => double.parse(m.group(1)!) == percent);
  }

  /// Parses the API's `discount_percentage`. Prefer [qualifier] from the API.
  static Discount? parseDiscount(
    dynamic raw, {
    String? evidence,
    String? qualifier,
  }) {
    if (raw == null) return null;
    final text = raw.toString().trim();
    if (text.isEmpty) return null;

    final normalizedQualifier = qualifier?.trim().toUpperCase();
    final pct = double.tryParse(text);
    if (pct != null) {
      if (pct <= 0) return null;
      final bool upTo;
      if (normalizedQualifier == 'UP_TO') {
        upTo = true;
      } else if (normalizedQualifier == 'EXACT') {
        upTo = false;
      } else {
        upTo = isUpToPercent(pct, evidence);
      }
      return Discount(
        type: 'percentage',
        value: pct,
        description: '${upTo ? 'Up to ' : ''}${_figure(pct)}% off',
        isUpTo: upTo,
        qualifier: normalizedQualifier,
      );
    }

    final match = RegExp(r'(\d+(\.\d+)?)').firstMatch(text);
    return Discount(
      type: 'text',
      value: match != null ? double.tryParse(match.group(1)!) : null,
      description: text,
      qualifier: normalizedQualifier,
    );
  }

  /// The bank's own figure without trailing zeros ("30", "7.5"). Never rounded:
  /// showing 7.5% as 8% would overstate the offer.
  static String _figure(num v) =>
      v == v.truncate() ? '${v.truncate()}' : '${double.parse(v.toStringAsFixed(2))}';

  /// Percentage for display ("30%"), or null when [discount] is not a clean
  /// percentage.
  static String? percentLabel(Discount? discount) {
    if (discount == null || discount.type != 'percentage') return null;
    final v = discount.value;
    if (v is! num) return null;
    return '${_figure(v)}%';
  }

  // ── Instalments and contact ────────────────────────────────────────────

  static final RegExp zeroInterest = RegExp(
    r'(?<![\d.])0\s*%|\binterest[\s-]?free\b',
    caseSensitive: false,
  );

  /// Months (ascending) the bank offers at 0% interest. Plans whose own wording
  /// does not say 0% are left out, because the API defaults their rate to 0.
  static List<int> zeroInterestMonths(BankOffer offer) {
    final months = {
      for (final p in offer.installmentPlans ?? const <InstallmentPlan>[])
        if (p.interestRate == 0 && zeroInterest.hasMatch(p.description))
          p.months,
    };
    return months.toList()..sort();
  }

  static final RegExp _phone = RegExp(
    r'(?<!\d)(?:\+94[\s-]?|0)(?:7[0-8]|11|2[1-8]|3[1-8]|4[1-7]|5[1-7]|6[3-7]|81|91)(?:[\s-]?\d){7}(?!\d)',
  );

  /// The shop's phone numbers as "0XX XXX XXXX", however the bank spaced them.
  /// Fragments are dropped. The terms are not searched: the numbers there are
  /// usually the bank's own call centre.
  static List<String> phoneNumbers(BankOffer offer) {
    final text = [...?offer.contact?.phone, offer.merchantLocation ?? ''].join(' ');
    return {
      for (final m in _phone.allMatches(text))
        () {
          final digits = m[0]!.replaceAll(RegExp(r'\D'), '');
          final n = '0${digits.substring(digits.length - 9)}';
          return '${n.substring(0, 3)} ${n.substring(3, 6)} ${n.substring(6)}';
        }(),
    }.toList();
  }

  // ── Validity (Sri Lanka calendar days) ─────────────────────────────────

  /// The calendar date of [instant] in Sri Lanka, as a UTC midnight value so
  /// two dates can be compared and subtracted without time-zone drift.
  static DateTime colomboDate(DateTime instant) {
    final c = instant.toUtc().add(colomboOffset);
    return DateTime.utc(c.year, c.month, c.day);
  }

  /// An offer stays valid through the whole of its last day (Sri Lanka time).
  static bool isExpired(ValidityPeriod validity, {DateTime? now}) {
    if (validity.hasNoConfiguredExpiry) return false;
    final today = colomboDate(now ?? DateTime.now());
    return colomboDate(validity.validUntil).isBefore(today);
  }

  /// Days remaining including today (0 = last day), or null when the offer has
  /// no configured expiry or has already expired.
  static int? daysLeft(ValidityPeriod validity, {DateTime? now}) {
    if (validity.hasNoConfiguredExpiry) return null;
    final today = colomboDate(now ?? DateTime.now());
    final days = colomboDate(validity.validUntil).difference(today).inDays;
    return days < 0 ? null : days;
  }

  static bool isEndingSoon(ValidityPeriod validity, {DateTime? now}) {
    final days = daysLeft(validity, now: now);
    return days != null && days <= 7;
  }

  // ── Terms statements (verbatim, never interpreted) ─────────────────────

  static final RegExp _capStatement = RegExp(
    r'(max(imum)?\s+(discount|saving|cashback)|discount\s+(is\s+)?(capped|limited)|capped\s+(at|to))',
    caseSensitive: false,
  );

  static final RegExp _minSpendStatement = RegExp(
    r'(min(imum)?\s+(spend|bill|transaction|purchase|value)|spend\s+(of\s+)?(at\s+least|over|above))',
    caseSensitive: false,
  );

  /// Term lines that mention a maximum-discount cap, quoted as written.
  static List<String> capStatements(Iterable<String> terms) =>
      terms.where((t) => _capStatement.hasMatch(t)).toList();

  /// Term lines that mention a minimum spend, quoted as written.
  static List<String> minSpendStatements(Iterable<String> terms) =>
      terms.where((t) => _minSpendStatement.hasMatch(t)).toList();

  // ── Location confidence ────────────────────────────────────────────────

  /// Scopes for which a map pin would be false precision.
  static const Set<String> _unpinnableScopes = {
    'ONLINE',
    'NATIONWIDE',
    'SELECTED_OUTLETS',
    'UNRESOLVED',
  };

  /// Heuristic when API `location_precision` is absent: a place-name-only
  /// geocode (e.g. "Colombo") is area-level, never a branch pin.
  static bool isAreaLevel(Location location) {
    final raw =
        (location.address.isNotEmpty ? location.address : location.name).trim();
    if (raw.isEmpty) return true;
    final place =
        raw
            .replaceFirst(
              RegExp(r',?\s*sri lanka\s*$', caseSensitive: false),
              '',
            )
            .trim();
    if (place.isEmpty) return true;
    final hasDigit = RegExp(r'\d').hasMatch(place);
    final hasComma = place.contains(',');
    final words = place.split(RegExp(r'\s+')).length;
    return !hasDigit && !hasComma && words <= 2;
  }

  /// Locations that are a real branch address rather than just an area.
  /// Street-level coords win over a stale API `AREA` stamp (unnormalized geos).
  static List<Location> confirmedBranches(BankOffer offer) {
    final precision = offer.locationPrecision?.trim().toUpperCase();
    if (precision == 'ONLINE' || precision == 'NATIONWIDE') {
      return const [];
    }
    final scope = offer.locationScope?.trim().toUpperCase();
    if (scope != null && _unpinnableScopes.contains(scope)) {
      return const [];
    }
    final streetLevel =
        offer.locations.where((l) => !isAreaLevel(l)).toList(growable: false);
    if (streetLevel.isNotEmpty) {
      return List<Location>.unmodifiable(streetLevel);
    }
    if (precision == 'AREA') return const [];
    if (precision == 'BRANCH') {
      return List<Location>.unmodifiable(offer.locations);
    }
    return const [];
  }

  static bool hasConfirmedBranch(BankOffer offer) {
    final precision = offer.locationPrecision?.trim().toUpperCase();
    if (precision == 'ONLINE' || precision == 'NATIONWIDE') {
      return false;
    }
    if (confirmedBranches(offer).isNotEmpty) return true;
    if (precision == 'BRANCH') return offer.locations.isNotEmpty;
    if (precision == 'AREA') return false;
    return !_unpinnableScopes.contains(offer.locationScope) &&
        offer.locations.any((l) => !isAreaLevel(l));
  }

  /// Only offers with a confirmed branch may be pinned or given a distance.
  static bool canShowOnMap(BankOffer offer) => hasConfirmedBranch(offer);
}
