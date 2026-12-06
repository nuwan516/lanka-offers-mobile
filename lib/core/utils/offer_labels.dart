/// Display helpers for offer title / merchant when CMS junk leaks through.
bool isJunkOfferLabel(String? value) {
  final text = (value ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (text.isEmpty) return true;
  if (RegExp(r'^Screenshot\b', caseSensitive: false).hasMatch(text)) {
    return true;
  }
  if (RegExp(r'\bwww\.bing\.com\b', caseSensitive: false).hasMatch(text)) {
    return true;
  }
  if (RegExp(r'^Image\s*\(\d+\)\s*$', caseSensitive: false).hasMatch(text)) {
    return true;
  }
  if (RegExp(r'^www$', caseSensitive: false).hasMatch(text)) return true;
  return false;
}

String displayMerchantName({
  required String merchantName,
  String? fallbackTitle,
}) {
  if (!isJunkOfferLabel(merchantName)) return merchantName.trim();
  if (fallbackTitle != null && !isJunkOfferLabel(fallbackTitle)) {
    return fallbackTitle.trim();
  }
  return 'Unknown merchant';
}

String displayOfferTitle({
  required String title,
  String? description,
  String? merchantName,
}) {
  final cleanedTitle = title.trim();
  if (cleanedTitle.isNotEmpty && !isJunkOfferLabel(cleanedTitle)) {
    return cleanedTitle;
  }

  final desc = (description ?? '').trim();
  if (desc.isNotEmpty) {
    final first = desc.split(RegExp(r'(?<=[.!?])\s+|Offer valid on ', caseSensitive: false)).first.trim();
    if (first.isNotEmpty && !isJunkOfferLabel(first)) {
      return first.length <= 140 ? first : '${first.substring(0, 137).trim()}…';
    }
  }

  final merchant = (merchantName ?? '').trim();
  if (merchant.isNotEmpty && !isJunkOfferLabel(merchant)) {
    return 'Offer at $merchant';
  }
  return 'Bank card offer';
}
