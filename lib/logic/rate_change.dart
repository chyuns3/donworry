import '../app/format.dart';
import '../models/product.dart';

/// 관심 상품의 마지막 금리 변화 (돈워리가 쌓은 기록, 세전 최고 금리).
/// 기록은 금리가 바뀐 날만 남으므로 마지막 두 점이 바로 직전 변화다. 바뀐 적이 없으면 null.
({RatePoint before, RatePoint after})? lastRateChange(Product p) {
  final h = p.rateHistory;
  if (h.length < 2) return null;
  return (before: h[h.length - 2], after: h.last);
}

/// '최고 금리 3.5% → 3.47% (12월 15일)'
String? rateChangeText(Product p, {bool easy = false}) {
  final c = lastRateChange(p);
  if (c == null) return null;
  final day = c.after.day;
  final change = '${pct(c.before.rate)}% → ${pct(c.after.rate)}%';
  final when = '${day.month}월 ${day.day}일';
  if (easy) {
    return c.after.rate > c.before.rate
        ? '이자를 올렸어요 $change ($when)'
        : '이자를 내렸어요 $change ($when)';
  }
  return '최고 금리 $change ($when)';
}
