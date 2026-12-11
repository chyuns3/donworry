import 'dart:math' as math;

import '../app/format.dart';
import '../models/product.dart';
import '../models/profile.dart';
import '../models/risk.dart';
import 'money_steps.dart';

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

/// 목표 금액에서 거꾸로 계산한 결과
class GoalPlan {
  const GoalPlan({
    required this.product,
    required this.months,
    required this.monthly,
    required this.result,
    this.skipped,
    this.overLimit = false,
  });

  /// 계산에 쓴 적금
  final Product product;
  final int months;

  /// 매달 넣을 돈 (1,000원 단위로 올림)
  final int monthly;
  final Interest result;

  /// 이자는 더 많지만 한 달 한도 때문에 못 쓴 적금
  final Product? skipped;

  /// 어느 적금도 한 달 한도 안에서 목표를 채울 수 없음
  final bool overLimit;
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
  static double afterTaxRate(Product p, Profile? profile) =>
      afterTaxOf(p.rate, p, profile);

  /// 아무 금리(기록된 지난 금리 등)를 이 사람 기준 세후로
  static double afterTaxOf(double rate, Product p, Profile? profile) {
    if (!p.kind.isSaving) return rate;
    return isTaxFree(p, profile) ? rate : rate * (1 - taxRate);
  }

  /// 금리 변화를 보는 기간 (마지막 기록에서 거꾸로)
  static const trendWindow = Duration(days: 183);

  /// 순위를 올려 주는 폭의 한도 (%p). 조금 낮은 상품은 앞지를 수 있어도 훨씬 좋은 상품은 못 앞지르게.
  static const maxRiseBonus = 0.3;

  /// 최근(약 6개월) 금리가 얼마나 바뀌었는지 (%p, 세전 최고 금리). 기록이 2개보다 적으면 0.
  static double recentRise(Product p) {
    final points = p.rateHistory;
    if (points.length < 2) return 0;
    final last = points.last;
    final from = last.day.subtract(trendWindow);
    final first = points.firstWhere((r) => !r.day.isBefore(from));
    return double.parse((last.rate - first.rate).toStringAsFixed(2));
  }

  /// 금리가 오르는 예금·적금에 주는 순위 보너스 (%p). 내리는 상품은 깎지 않는다.
  static double riseBonus(Product p) {
    if (!p.kind.isSaving) return 0;
    return recentRise(p).clamp(0, maxRiseBonus).toDouble();
  }

  /// 순위를 매길 때 쓰는 값: 세후 금리 + 금리 상승 보너스
  static double rankScore(Product p, Profile profile) =>
      afterTaxRate(p, profile) + riseBonus(p);

  /// '가장 유리해요'는 순위가 아니라 세후 금리가 가장 높은 상품에만 붙인다.
  static Product? bestSaving(List<Product> list, Profile? profile) {
    Product? best;
    for (final p in list.where((p) => p.kind.isSaving && p.kind != ProductKind.parking)) {
      if (best == null || afterTaxRate(p, profile) > afterTaxRate(best, profile)) {
        best = p;
      }
    }
    return best;
  }

  /// 성향의 추천 비율에서 이 상품의 위험 등급(= 상품 종류)이 차지하는 몫(%). 없으면 0.
  /// 예) 적극투자형: 지수 ETF 40, 예금·적금 30, 주식 20, 채권형 10
  static int share(Product p, RiskType type) {
    for (final (_, percent, risk) in type.allocation) {
      if (risk == p.risk) return percent;
    }
    return 0;
  }

  /// 성향보다 위험한 상품과 가입할 수 없는 상품을 빼고,
  /// 성향의 추천 비율이 큰 종류부터 보여 준다. 그래서 성향마다 순위가 달라진다.
  /// - 안정형·안정추구형·위험중립형: 예금·적금이 먼저
  /// - 적극투자형·공격투자형: 지수 ETF가 예금·적금보다 먼저
  /// 같은 종류 안에서는 예금·적금은 세후 금리 높은 순(최근 금리가 오르면 최대 0.3%p만큼 앞으로),
  /// 투자 상품은 위험 낮은 순.
  /// 파킹통장은 비상금이 석 달 치가 안 되는 사람(돈 모으는 순서 1단계)에게만, 맨 앞에 보여 준다.
  static List<Product> recommend(List<Product> all, Profile profile) {
    // 비상금 답이 없으면(진단 전 등) 권하지 않는다
    final needsEmergency = profile.emergency != null && MoneySteps.current(profile) == 0;
    final list = all
        .where((p) => p.risk <= profile.type.level && canJoin(p, profile.age))
        .where((p) => p.kind != ProductKind.parking || needsEmergency)
        .toList();
    list.sort((a, b) => compare(a, b, profile));
    // 파킹통장은 3개까지만 (비상금 통장은 하나면 충분해서 목록을 길게 하지 않는다)
    var parking = 0;
    list.removeWhere((p) => p.kind == ProductKind.parking && ++parking > maxParking);
    return list;
  }

  static const maxParking = 3;

  /// 추천 순서: 파킹통장(기본 금리 순) → 추천 비율이 큰 종류 → 같은 종류 안에서는
  /// 예금·적금은 세후 금리 + 오름 보너스, 투자는 위험 낮은 순. 검색·분류별 보기도 이 순서를 쓴다.
  static int compare(Product a, Product b, Profile profile) {
    final aParking = a.kind == ProductKind.parking;
    if (aParking != (b.kind == ProductKind.parking)) return aParking ? -1 : 1;
    // 비상금은 확실히 받는 금리가 중요해서 기본 금리 순
    if (aParking) return (b.baseRate ?? b.rate).compareTo(a.baseRate ?? a.rate);
    final byShare = share(b, profile.type).compareTo(share(a, profile.type));
    if (byShare != 0) return byShare;
    if (a.kind.isSaving != b.kind.isSaving) return a.kind.isSaving ? -1 : 1;
    if (a.kind.isSaving) {
      return rankScore(b, profile).compareTo(rankScore(a, profile));
    }
    final byRisk = a.risk.compareTo(b.risk);
    return byRisk != 0 ? byRisk : b.rate.compareTo(a.rate);
  }

  /// 내 성향보다 위험한 상품인가 (적합성 원칙: 추천하지 않고, 직접 찾아볼 때만 경고와 함께)
  static bool aboveProfile(Product p, Profile? profile) =>
      profile != null && p.risk > profile.type.level;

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

  /// 쉬운 말 모드 카드의 한 줄: 퍼센트 대신 받는 돈으로.
  /// 예금·파킹통장은 100만 원(이 금리 한도가 더 작으면 한도만큼)을 맡겼을 때, 적금은 한 달 10만 원씩(한도가 더 작으면 한도만큼) 넣었을 때,
  /// 최대 금리로 세금을 뗀 이자. 투자 상품은 약속된 이자가 없어서 null.
  static String? easyGain(Product p, Profile? profile) {
    if (!p.kind.isSaving) return null;
    final when = p.months == 12 ? '1년' : '${p.months}개월';
    if (p.kind == ProductKind.savings) {
      final monthly = math.min(p.maxMonthly ?? 100000, 100000);
      final net = interest(p, monthly, profile).net;
      return '한 달 ${manWon(monthly)}씩 $when 넣으면 세금 떼고 이자 ${won(net)}';
    }
    // 이 금리를 주는 금액에 한도가 있으면 그 한도만큼만 (부풀려 보이지 않게)
    final amount = math.min(p.rateUpTo ?? 1000000, 1000000);
    final net = interest(p, amount, profile).net;
    return '${manWon(amount)} 넣으면 $when 뒤 세금 떼고 이자 ${won(net)}';
  }

  /// 나쁜 해에 줄어들 수 있는 정도 (위험 등급별 어림값, 과거 큰 하락을 단순하게 묶은 값)
  /// 좋을 때만 보여 주지 않으려고 상세 화면에 함께 보여 준다.
  static double badYearDrop(Product p) => switch (p.risk) {
        <= 1 => 0,
        2 => 0.05,
        3 => 0.20,
        4 => 0.30,
        _ => 0.60,
      };

  /// 목록·상세·관심 상품에서 함께 쓰는 금리 한 줄
  /// 매달 같은 돈을 단리 적금에 넣었을 때 (기간을 바꿔 계산할 수 있게 분리)
  static Interest savingsInterest({
    required int monthly,
    required int months,
    required double rate,
    required bool taxFree,
  }) {
    final gross = monthly * (rate / 100) * (months * (months + 1) / 2) / 12;
    return Interest(
      principal: monthly * months,
      gross: gross.round(),
      tax: taxFree ? 0 : (gross * taxRate).round(),
    );
  }

  /// 목표 금액을 채우려면 매달 얼마를 넣어야 하는지 (savingsInterest의 역산)
  static int monthlyForGoal({
    required int target,
    required int months,
    required double rate,
    required bool taxFree,
  }) {
    final keep = taxFree ? 1.0 : 1 - taxRate;
    final factor = months + (rate / 100) * months * (months + 1) / 24 * keep;
    var monthly = ((target / factor) / 1000).ceil() * 1000;
    // 반올림 때문에 몇 원 모자라면 1,000원씩 올린다.
    while (savingsInterest(
          monthly: monthly,
          months: months,
          rate: rate,
          taxFree: taxFree,
        ).total <
        target) {
      monthly += 1000;
    }
    return monthly;
  }

  /// 가입할 수 있는 적금 중 세후 금리가 높은 것부터, 한 달 한도 안에 드는 것으로 계산한다.
  static GoalPlan? planGoal(
    List<Product> all,
    Profile profile, {
    required int target,
    required int months,
  }) {
    final candidates = all
        .where((p) => p.kind == ProductKind.savings && canJoin(p, profile.age))
        .toList()
      ..sort((a, b) =>
          afterTaxRate(b, profile).compareTo(afterTaxRate(a, profile)));
    if (candidates.isEmpty) return null;

    GoalPlan plan(Product p, {Product? skipped, bool overLimit = false}) {
      final taxFree = isTaxFree(p, profile);
      final monthly = monthlyForGoal(
        target: target,
        months: months,
        rate: p.rate,
        taxFree: taxFree,
      );
      return GoalPlan(
        product: p,
        months: months,
        monthly: monthly,
        result: savingsInterest(
          monthly: monthly,
          months: months,
          rate: p.rate,
          taxFree: taxFree,
        ),
        skipped: skipped,
        overLimit: overLimit,
      );
    }

    final best = candidates.first;
    for (final p in candidates) {
      final candidate = plan(p, skipped: identical(p, best) ? null : best);
      final limit = p.maxMonthly;
      if (limit == null || candidate.monthly <= limit) return candidate;
    }
    return plan(best, overLimit: true);
  }

  /// 목록·공유·목표 화면의 금리 한 줄. 예금·적금은 최대 금리와 기본 금리 (세전).
  static String rateText(Product p, Profile? profile, {bool easy = false}) {
    if (p.kind.isSaving) {
      final max = pct(p.rate);
      if (p.bonusRate > 0) {
        final base = pct(p.baseRate!);
        return easy ? '1년에 최대 $max% (기본 $base%)' : '최대 연 $max% (기본 $base%)';
      }
      return easy ? '1년에 $max%' : '연 $max%';
    }
    if (p.rate <= 0) {
      return easy ? '얼마나 늘지 알 수 없어요' : '수익을 예측하기 어려워요';
    }
    return easy
        ? '보통 1년에 ${pct(p.rate)}% 늘었어요'
        : '기대 수익 연 ${pct(p.rate)}%';
  }

  /// 큰 숫자 아래 세금 한 줄. 일반: '세후 최대 연 3.89%', 쉬운 말: '세금 떼면 1년에 최대 3.89%'
  static String taxText(Product p, Profile? profile, {bool easy = false}) {
    final rate = pct(afterTaxRate(p, profile));
    final most = p.bonusRate > 0 ? '최대 ' : '';
    if (isTaxFree(p, profile)) {
      return easy ? '세금 없이 1년에 $most$rate%' : '비과세 $most연 $rate%';
    }
    return easy ? '세금 떼면 1년에 $most$rate%' : '세후 $most연 $rate%';
  }

  static String reason(Product p, Profile profile,
      {bool best = false, bool easy = false}) {
    if (p.kind == ProductKind.parking) {
      final rate = pct(afterTaxRate(p, profile));
      return easy
          ? '비상금은 급할 때 바로 꺼낼 수 있어야 해요. 이 통장은 언제든 넣고 빼고, 하루만 넣어 둬도 이자가 붙어요. 세금 떼면 1년에 $rate%예요.'
          : '비상금이 아직 석 달 치가 안 돼요. 비상금은 언제든 꺼낼 수 있어야 해서, 하루만 맡겨도 이자가 붙는 파킹통장을 먼저 권해요. 세후 연 $rate%예요';
    }
    final rise = riseNote(p, easy: easy);
    if (easy) return '${_easyReason(p, profile, best: best)}$rise';
    final bestText = best ? '. 비교한 상품 중 가장 유리해요' : '';
    if (p.kind.isSaving) {
      final rate = pct(afterTaxRate(p, profile));
      if (isTaxFree(p, profile)) {
        return '만 65세 이상이라 비과세로 가입할 수 있어요. 비과세 최대 연 $rate%를 받아요$bestText$rise';
      }
      if (p.maxAge != null) {
        return '만 ${p.maxAge}세 이하만 가입할 수 있어서 금리가 높아요. 세후 최대 연 $rate%예요$bestText$rise';
      }
      return '원금이 보장되고, 세후 최대 연 $rate%를 받아요$bestText$rise';
    }
    return '${profile.type.label}이 감수할 수 있는 위험 안에 있어요. 다만 원금을 잃을 수도 있어요';
  }

  /// 금리가 '높아 보이는' 상품인가: 우대금리가 크거나(1%p 이상), 한도·판매 한정이 있거나,
  /// 시중 평균보다 1%p 넘게 높을 때. 이런 상품은 카드에 이유를 한 줄 붙인다.
  static bool looksHigh(Product p) {
    if (!p.kind.isSaving) return false;
    if (p.kind == ProductKind.parking) return p.rateUpTo != null || p.bonusRate >= 1;
    final avg = p.market?.points.isNotEmpty == true ? p.market!.points.last.rate : null;
    return p.bonusRate >= 1 ||
        p.saleLimits.isNotEmpty ||
        (avg != null && p.rate - avg >= 1);
  }

  /// 금리가 높은 이유 (제한·조건). 상세 화면에 모두, 카드에는 짧게.
  static List<String> highRateReasons(Product p, Profile? profile, {bool easy = false}) {
    if (!p.kind.isSaving) return const [];
    if (p.kind == ProductKind.parking) {
      return [
        if (p.bonusRate > 0)
          easy
              ? '조건을 다 채워야 1년에 최대 ${pct(p.rate)}%예요. 조건 없이는 ${pct(p.baseRate!)}%예요'
              : '우대 조건을 모두 채워야 최대 연 ${pct(p.rate)}%예요. 기본은 연 ${pct(p.baseRate!)}%예요',
        if (p.rateUpTo != null)
          easy
              ? '${manWon(p.rateUpTo!)}까지만 1년에 ${pct(p.rate)}%예요. 넘는 돈은 이자가 적어요'
              : '${manWon(p.rateUpTo!)}까지만 연 ${pct(p.rate)}%예요. 넘는 돈은 금리가 낮아요',
        easy
            ? '이자는 은행이 언제든 바꿀 수 있어요'
            : '금리는 은행이 언제든 바꿀 수 있어요 (정해진 기간이 없어서)',
        easy ? '예금보다 이자가 적은 대신 언제든 꺼낼 수 있어요' : '예금보다 금리가 낮은 대신 언제든 꺼낼 수 있어요',
      ];
    }
    final out = <String>[];
    if (p.bonusRate > 0) {
      out.add(easy
          ? '조건을 다 채워야 1년에 최대 ${pct(p.rate)}%예요. 조건 없이는 ${pct(p.baseRate!)}%예요'
          : '우대 조건을 모두 채워야 최대 연 ${pct(p.rate)}%예요. 기본은 연 ${pct(p.baseRate!)}%예요');
    }
    if (p.firstCustomerOnly) {
      out.add(easy ? '이 은행을 처음 쓰는 사람만 들 수 있어요' : '이 은행과 처음 거래하는 고객만 가입할 수 있어요');
    } else if (p.firstCustomerBonus) {
      out.add(easy ? '이 은행을 처음 쓰면 이자를 더 줘요' : '이 은행과 처음 거래해야 받는 우대금리가 있어요');
    }
    if (p.kind == ProductKind.savings && p.maxMonthly != null) {
      final most = savingsInterest(
        monthly: p.maxMonthly!,
        months: p.months,
        rate: p.rate,
        taxFree: isTaxFree(p, profile),
      );
      out.add(easy
          ? '한 달에 ${manWon(p.maxMonthly!)}까지만 넣을 수 있어서, 다 채워도 ${p.months}달 이자는 ${won(most.net)}이에요'
          : '한 달 ${manWon(p.maxMonthly!)}까지만 넣을 수 있어요. 최대로 넣고 우대를 다 받아도 ${p.months}개월 이자는 세후 ${won(most.net)}이에요');
    }
    if (p.kind == ProductKind.savings) {
      out.add(easy
          ? '적금은 늦게 넣은 돈일수록 이자가 짧게 붙어서, 받는 이자가 금리보다 적어 보여요'
          : '적금은 매달 넣은 돈마다 남은 기간만큼만 이자가 붙어요. 모은 돈 전체를 1년 맡긴 예금보다 이자가 절반쯤이에요');
    }
    out.add(easy ? '${p.months}달 동안 넣어 둬야 이 이자를 받아요' : '${p.months}개월을 채워야 이 금리를 받아요. 중간에 찾으면 이자가 크게 줄어요');
    if (p.maxAge != null) {
      out.add(easy ? '만 ${p.maxAge}세까지만 들 수 있어요' : '만 ${p.maxAge}세 이하만 가입할 수 있어요');
    }
    if (p.onePerPerson) out.add(easy ? '한 사람에 하나만 만들 수 있어요' : '한 사람에 한 계좌만 만들 수 있어요');
    for (final s in p.saleLimits) {
      out.add(easy ? '정해진 때·수만 팔아요 ($s)' : '판매 기간·수량이 정해져 있어요 ($s)');
    }
    return out;
  }

  /// 카드에 붙이는 짧은 한 줄: '높은 이유: 한 달 30만 원 · 우대 +11%p · 판매 한정'
  static String? highRateShort(Product p, {bool easy = false}) {
    if (!looksHigh(p)) return null;
    if (p.kind == ProductKind.parking) {
      final parts = [
        if (p.bonusRate > 0) easy ? '조건 채워야 +${pct(p.bonusRate)}%' : '우대 +${pct(p.bonusRate)}%p 포함',
        if (p.rateUpTo != null) '${manWon(p.rateUpTo!)}까지만',
        easy ? '이자는 바뀔 수 있어요' : '금리 수시 변경',
      ];
      return '${easy ? '이자가 높은 까닭' : '금리가 높은 이유'}: ${parts.join(' · ')}';
    }
    final parts = <String>[
      if (p.bonusRate > 0) easy ? '조건 채워야 +${pct(p.bonusRate)}%' : '우대 +${pct(p.bonusRate)}%p 포함',
      if (p.kind == ProductKind.savings && p.maxMonthly != null) '한 달 ${manWon(p.maxMonthly!)}까지',
      if (p.firstCustomerOnly || p.firstCustomerBonus) easy ? '처음인 사람' : '첫 거래',
      if (p.saleLimits.isNotEmpty) easy ? '정해진 때만' : '판매 한정',
      '${p.months}${easy ? '달' : '개월'}',
    ];
    return '${easy ? '이자가 높은 까닭' : '금리가 높은 이유'}: ${parts.join(' · ')}';
  }

  /// 금리가 올라 순위를 올렸으면 그 이유 한 문장 (앞에 마침표·띄어쓰기 포함)
  static String riseNote(Product p, {bool easy = false}) {
    final bonus = riseBonus(p);
    if (bonus <= 0) return '';
    final rise = pct(recentRise(p));
    return easy
        ? ' 요즘 이자가 $rise% 올라서 앞에 보여 드려요.'
        : '. 최근 금리가 $rise%p 올라 순위를 올렸어요';
  }

  static String _easyReason(Product p, Profile profile, {bool best = false}) {
    final bestText = best ? ' 보여 드린 것 중 이자를 가장 많이 줘요.' : '';
    if (p.kind.isSaving) {
      final example = interest(p, 1000000, profile);
      final per = p.kind == ProductKind.savings
          ? '매달 100만 원씩 ${p.months}달 넣으면'
          : '100만 원을 ${p.months}달 맡기면';
      final head = isTaxFree(p, profile)
          ? '만 65세가 넘어서 이자에 세금을 안 내요.'
          : p.maxAge != null
              ? '만 ${p.maxAge}세까지만 들 수 있어서 이자를 더 줘요.'
              : '넣은 돈이 줄어들지 않아요.';
      return '$head $per 이자로 ${won(example.net)}을 더 받아요.$bestText';
    }
    return '내 답에 맞는 범위 안에 있어요. 하지만 넣은 돈보다 줄어들 수 있어요.';
  }
}
