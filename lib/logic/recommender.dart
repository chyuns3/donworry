import '../app/format.dart';
import '../models/product.dart';
import '../models/profile.dart';
import '../models/risk.dart';

class Diagnosis {
  const Diagnosis(this.type, this.notes);

  final RiskType type;
  final List<String> notes;
}

class Interest {
  const Interest({
    required this.principal,
    required this.gross,
    required this.tax,
  });

  final int principal;
  final int gross;
  final int tax;

  int get net => gross - tax;
  int get total => principal + net;
}

/// 추천 규칙. 화면과 분리해 두어 단위 테스트로 판정한다 (docs/goal.md 성공 기준).
class Recommender {
  Recommender._();

  /// 이자소득세 14% + 지방소득세 1.4%
  static const taxRate = 0.154;

  static Diagnosis diagnose({
    required int age,
    required Map<String, int> scores,
  }) {
    final total = scores.values.fold<int>(0, (sum, s) => sum + s);
    var level = switch (total) {
      <= 3 => 1,
      <= 7 => 2,
      <= 11 => 3,
      <= 14 => 4,
      _ => 5,
    };
    final notes = <String>[];
    if (scores['loss'] == 0 && level > 1) {
      level = 1;
      notes.add('원금을 꼭 지키고 싶다고 하셔서 원금이 보장되는 상품만 보여 드려요');
    }
    if (age >= 65 && level > 3) {
      level = 3;
      notes.add('만 65세 이상이라 손실 위험이 큰 상품은 빼고 보여 드려요');
    }
    if (scores['emergency'] == 0 && level > 2) {
      level = 2;
      notes.add('비상금이 아직 없어서 원금을 잃을 수 있는 상품은 줄였어요');
    }
    return Diagnosis(RiskType.fromLevel(level), notes);
  }

  static bool canJoin(Product p, int age) =>
      (p.minAge == null || age >= p.minAge!) &&
      (p.maxAge == null || age <= p.maxAge!);

  static bool isTaxFree(Product p, Profile? profile) =>
      p.kind.isSaving && p.taxFreeEligible && (profile?.isSenior ?? false);

  /// 예금·적금은 세후 금리, 투자 상품은 기대 수익률 그대로
  static double afterTaxRate(Product p, Profile? profile) {
    if (!p.kind.isSaving) return p.rate;
    return isTaxFree(p, profile) ? p.rate : p.rate * (1 - taxRate);
  }

  /// 성향보다 위험한 상품과 가입할 수 없는 상품을 빼고,
  /// 예금·적금(세후 금리 높은 순) → 투자 상품(위험 낮은 순) 순서로 정렬한다.
  static List<Product> recommend(List<Product> all, Profile profile) {
    final list = all
        .where((p) => p.risk <= profile.type.level && canJoin(p, profile.age))
        .toList();
    list.sort((a, b) {
      if (a.kind.isSaving != b.kind.isSaving) return a.kind.isSaving ? -1 : 1;
      if (a.kind.isSaving) {
        return afterTaxRate(b, profile).compareTo(afterTaxRate(a, profile));
      }
      final byRisk = a.risk.compareTo(b.risk);
      return byRisk != 0 ? byRisk : b.rate.compareTo(a.rate);
    });
    return list;
  }

  /// 단리 기준. 적금은 매달 같은 금액을 넣는다고 본다.
  static Interest interest(Product p, int amount, Profile? profile) {
    final r = p.rate / 100;
    final n = p.months;
    final double gross;
    final int principal;
    if (p.kind == ProductKind.savings) {
      gross = amount * r * (n * (n + 1) / 2) / 12;
      principal = amount * n;
    } else {
      gross = amount * r * n / 12;
      principal = amount;
    }
    final noTax = !p.kind.isSaving || isTaxFree(p, profile);
    return Interest(
      principal: principal,
      gross: gross.round(),
      tax: noTax ? 0 : (gross * taxRate).round(),
    );
  }

  static String reason(Product p, Profile profile, {bool best = false}) {
    final bestText = best ? '. 비교한 상품 중 가장 유리해요' : '';
    if (p.kind.isSaving) {
      final rate = pct(afterTaxRate(p, profile));
      if (isTaxFree(p, profile)) {
        return '만 65세 이상이라 비과세로 가입할 수 있어요. 세금 없이 연 $rate%를 받아요$bestText';
      }
      if (p.maxAge != null) {
        return '만 ${p.maxAge}세 이하만 가입할 수 있어서 금리가 높아요. 세금을 빼고 연 $rate%예요$bestText';
      }
      return '원금이 보장되고, 세금을 빼고 연 $rate%를 받아요$bestText';
    }
    return '${profile.type.label}이 감수할 수 있는 위험 안에 있어요. 다만 원금을 잃을 수도 있어요';
  }
}
