class Discount {
  final String type; // 'percentage', 'amount', 'bogo', 'installment', 'text'
  final dynamic value; // Can be double, String, etc.
  final String description;

  /// True only when the bank's own wording (or API `discount_qualifier`) says "up to".
  final bool isUpTo;

  /// API additive field when present: EXACT | UP_TO | UNSPECIFIED.
  final String? qualifier;

  Discount({
    required this.type,
    required this.value,
    required this.description,
    this.isUpTo = false,
    this.qualifier,
  });
}
