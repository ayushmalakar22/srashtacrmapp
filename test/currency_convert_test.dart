import 'package:flutter_test/flutter_test.dart';
import 'package:srashtacrmapp/utils/currency_convert.dart';

void main() {
  const inr = '3', usd = '1', eur = '2';
  const rates = {usd: 80, eur: '90'};
  const item = {'rate': '1600.00', 'rate_currency_2': '25.00'};

  test('item price is converted, or its own currency price is used', () {
    expect(itemRateIn(item, inr, inr, rates), 1600);
    expect(itemRateIn(item, usd, inr, rates), 20);
    expect(itemRateIn(item, eur, inr, rates), 25);
  });

  test('no exchange rate gives no price, not the base number', () {
    expect(itemRateIn(item, usd, inr, const {}), isNull);
  });

  test('amounts convert between currencies', () {
    expect(convertAmount(20, rates, usd, inr, inr), 1600);
    expect(convertAmount(9, rates, usd, eur, inr), 8);
    expect(convertAmount(5, const {}, usd, usd, inr), 5);
  });
}
