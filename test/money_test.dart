import 'package:expense_tracker/core/money/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formats rupees with Indian grouping', () {
    expect(
      formatMoney(12345600, symbol: '₹', currencyCode: 'INR'),
      '₹1,23,456.00',
    );
    expect(formatMoney(123450, symbol: '₹', currencyCode: 'INR'), '₹1,234.50');
    expect(formatMoney(100, symbol: '₹', currencyCode: 'INR'), '₹1.00');
    expect(formatMoney(0, symbol: '₹', currencyCode: 'INR'), '₹0.00');
    expect(formatMoney(-250, symbol: '₹', currencyCode: 'INR'), '-₹2.50');
  });

  test('formats other currencies in groups of three', () {
    expect(
      formatMoney(123456789, symbol: r'$', currencyCode: 'USD'),
      r'$1,234,567.89',
    );
  });

  test('parses keypad text into paise', () {
    expect(minorFromDecimal('0'), 0);
    expect(minorFromDecimal('12'), 1200);
    expect(minorFromDecimal('12.5'), 1250);
    expect(minorFromDecimal('12.50'), 1250);
    expect(minorFromDecimal('0.05'), 5);
    expect(minorFromDecimal('12.'), 1200);
    expect(minorFromDecimal(''), 0);
    expect(minorFromDecimal('.5'), 50);
  });

  test('keypad rejects extra decimals and leading zeros', () {
    final amount = AmountText.zero
        .push('0')
        .push('1')
        .push('2')
        .push('.')
        .push('5')
        .push('.')
        .push('9');
    expect(amount.raw, '12.59');
    expect(amount.minor, 1259);
    expect(amount.backspace().backspace().raw, '12.');
    expect(AmountText('12.59').push('1').raw, '12.59');
  });

  test('round-trips stored amounts onto the keypad', () {
    expect(rawFromMinor(1200), '12');
    expect(rawFromMinor(1250), '12.5');
    expect(rawFromMinor(1205), '12.05');
    expect(rawFromMinor(5), '0.05');
  });
}
