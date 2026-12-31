/// Exchange rates are "1 unit of currency = X units of the base currency",
/// keyed by currency id, as set by the admin in Company Settings.
double? rateToBase(Map rates, String? currency, String? base) {
  if (currency == null || currency == base) return 1;
  final r = double.tryParse('${rates[currency] ?? ''}');
  return r == null || r <= 0 ? null : r;
}

/// [amount] in currency [from] expressed in currency [to], rounded to 2
/// places; null when a needed exchange rate has not been set.
double? convertAmount(
    double amount, Map rates, String? from, String? to, String? base) {
  if (from == to) return amount;
  final f = rateToBase(rates, from, base);
  final t = rateToBase(rates, to, base);
  if (f == null || t == null) return null;
  return (amount * f / t * 100).round() / 100;
}

/// Price of a catalog item in [currency]: the item's own price for that
/// currency if it has one, else its base price converted. Null when neither.
double? itemRateIn(Map item, String? currency, String? base, Map rates) {
  if (currency != null && currency != base) {
    final own = double.tryParse('${item['rate_currency_$currency'] ?? ''}');
    if (own != null && own > 0) return own;
  }
  final price = double.tryParse('${item['rate'] ?? ''}') ?? 0;
  return convertAmount(price, rates, base, currency, base);
}
