String formatMoney(
  int minorUnits, {
  required String symbol,
  required String currencyCode,
}) {
  final negative = minorUnits < 0;
  final absolute = minorUnits.abs();
  final major = absolute ~/ 100;
  final fraction = (absolute % 100).toString().padLeft(2, '0');
  final grouped = _groupMajor(major, currencyCode);
  final text = '$symbol$grouped.$fraction';
  return negative ? '-$text' : text;
}

String formatSignedMoney(
  int minorUnits, {
  required String symbol,
  required String currencyCode,
  required bool income,
}) {
  final formatted = formatMoney(
    minorUnits.abs(),
    symbol: symbol,
    currencyCode: currencyCode,
  );
  return income ? '+$formatted' : '−$formatted';
}

String formatAmountTyping(
  String raw, {
  required String symbol,
  required String currencyCode,
}) {
  if (raw.isEmpty || raw == '0') return '${symbol}0';
  final parts = raw.split('.');
  final major = int.tryParse(parts.first.isEmpty ? '0' : parts.first) ?? 0;
  final grouped = _groupMajor(major, currencyCode);
  if (parts.length == 1) return '$symbol$grouped';
  return '$symbol$grouped.${parts[1]}';
}

int minorFromDecimal(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty || trimmed == '.') return 0;
  final negative = trimmed.startsWith('-');
  final value = negative ? trimmed.substring(1) : trimmed;
  final parts = value.split('.');
  if (parts.length > 2) return 0;
  final major = int.tryParse(parts.first.isEmpty ? '0' : parts.first);
  if (major == null) return 0;
  var fraction = parts.length == 2 ? parts[1] : '';
  if (fraction.length > 2) fraction = fraction.substring(0, 2);
  fraction = fraction.padRight(2, '0');
  final fractionValue = int.tryParse(fraction);
  if (fractionValue == null) return 0;
  final minor = major * 100 + fractionValue;
  return negative ? -minor : minor;
}

String rawFromMinor(int minorUnits) {
  final absolute = minorUnits.abs();
  final major = absolute ~/ 100;
  final fraction = (absolute % 100).toString().padLeft(2, '0');
  if (fraction == '00') return '$major';
  if (fraction.endsWith('0')) return '$major.${fraction[0]}';
  return '$major.$fraction';
}

class AmountText {
  const AmountText(this.raw);

  static const zero = AmountText('0');

  final String raw;

  int get minor => minorFromDecimal(raw);

  AmountText push(String key) {
    if (key == '.') {
      if (raw.contains('.')) return this;
      if (raw.isEmpty) return const AmountText('0.');
      return AmountText('$raw.');
    }
    if (!_isDigit(key)) return this;
    final dot = raw.indexOf('.');
    if (dot >= 0) {
      if (raw.substring(dot + 1).length >= 2) return this;
      return AmountText('$raw$key');
    }
    if (raw.isEmpty || raw == '0') return AmountText(key);
    if (raw.length >= 8) return this;
    return AmountText('$raw$key');
  }

  AmountText backspace() {
    if (raw.isEmpty || raw == '0') return zero;
    final next = raw.substring(0, raw.length - 1);
    if (next.isEmpty) return zero;
    return AmountText(next);
  }
}

bool _isDigit(String key) {
  if (key.length != 1) return false;
  final code = key.codeUnitAt(0);
  return code >= 48 && code <= 57;
}

String _groupMajor(int major, String currencyCode) {
  if (currencyCode.toUpperCase() == 'INR') return _groupIndian(major);
  return _groupWestern(major);
}

String _groupIndian(int major) {
  final digits = major.toString();
  if (digits.length <= 3) return digits;
  final lastThree = digits.substring(digits.length - 3);
  var rest = digits.substring(0, digits.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.add(rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.add(rest);
  return '${parts.reversed.join(',')},$lastThree';
}

String _groupWestern(int major) {
  final digits = major.toString();
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    final remaining = digits.length - index;
    if (index > 0 && remaining % 3 == 0) buffer.write(',');
    buffer.write(digits[index]);
  }
  return buffer.toString();
}
