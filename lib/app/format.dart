/// 1234567 → 1,234,567
String comma(int n) {
  final digits = n.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return n < 0 ? '-$buffer' : buffer.toString();
}

/// 1234567 → 1,234,567원
String won(int n) => '${comma(n)}원';

/// 10000000 → 1,000만 원, 나누어떨어지지 않으면 원 단위
String manWon(int n) {
  if (n >= 10000 && n % 10000 == 0) return '${comma(n ~/ 10000)}만 원';
  return won(n);
}

/// 3.20 → 3.2, 3.00 → 3, 2.79 → 2.79
String pct(double value) {
  var s = value.toStringAsFixed(2);
  if (s.endsWith('0')) s = s.substring(0, s.length - 1);
  if (s.endsWith('.0')) s = s.substring(0, s.length - 2);
  return s;
}

/// 2026-12-09 → 2026.12.09
String dotDate(DateTime d) =>
    '${d.year}.${d.month.toString().padLeft(2, '0')}.${d.day.toString().padLeft(2, '0')}';
