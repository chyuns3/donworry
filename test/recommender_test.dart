import 'package:donworry/data/mock_products.dart';
import 'package:donworry/logic/recommender.dart';
import 'package:donworry/models/product.dart';
import 'package:donworry/models/profile.dart';
import 'package:donworry/models/risk.dart';
import 'package:flutter_test/flutter_test.dart';

/// docs/goal.md 성공 기준: 페르소나 3명에게 성향보다 위험한 상품이 추천되는 경우 0건
Profile diagnose(int age, Map<String, int> scores) {
  final d = Recommender.diagnose(age: age, scores: scores);
  return Profile(age: age, type: d.type, notes: d.notes, scores: scores);
}

void main() {
  final youngStable = diagnose(25, {
    'purpose': 1,
    'period': 2,
    'loss': 0,
    'experience': 0,
    'emergency': 1,
    'share': 2,
  });
  final seniorStable = diagnose(70, {
    'purpose': 2,
    'period': 0,
    'loss': 0,
    'experience': 0,
    'emergency': 2,
    'share': 2,
  });
  final youngAggressive = diagnose(30, {
    'purpose': 3,
    'period': 3,
    'loss': 3,
    'experience': 3,
    'emergency': 2,
    'share': 3,
  });

  group('페르소나 3명', () {
    test('25세 사회 초년생은 안정형이고 원금 보장 상품만 추천된다', () {
      expect(youngStable.type, RiskType.stable);
      final list = Recommender.recommend(mockProducts, youngStable);
      expect(list, isNotEmpty);
      expect(list.where((p) => p.risk > youngStable.type.level), isEmpty);
      expect(list.every((p) => p.kind.isSaving), isTrue);
    });

    test('70세 어르신은 안정형이고 위험한 상품이 0건, 비과세가 적용된다', () {
      expect(seniorStable.type, RiskType.stable);
      final list = Recommender.recommend(mockProducts, seniorStable);
      expect(list.where((p) => p.risk > seniorStable.type.level), isEmpty);
      final deposit = list.firstWhere((p) => p.kind == ProductKind.deposit);
      expect(Recommender.isTaxFree(deposit, seniorStable), isTrue);
      expect(Recommender.afterTaxRate(deposit, seniorStable), deposit.rate);
    });

    test('30세 공격투자형은 성향 안의 모든 상품을 볼 수 있다', () {
      expect(youngAggressive.type, RiskType.aggressive);
      final list = Recommender.recommend(mockProducts, youngAggressive);
      expect(list.where((p) => p.risk > youngAggressive.type.level), isEmpty);
      expect(list.any((p) => p.kind == ProductKind.crypto), isTrue);
    });
  });

  group('진단 규칙', () {
    test('만 65세 이상은 점수가 높아도 위험중립형까지만', () {
      final p = diagnose(70, {
        'purpose': 3,
        'period': 3,
        'loss': 3,
        'experience': 3,
        'emergency': 2,
        'share': 3,
      });
      expect(p.type, RiskType.neutral);
      expect(p.notes, isNotEmpty);
    });

    test('나이 조건이 맞지 않는 상품은 빠진다', () {
      final young = Recommender.recommend(mockProducts, youngStable);
      final senior = Recommender.recommend(mockProducts, seniorStable);
      expect(young.any((p) => p.minAge != null && p.minAge! > 25), isFalse);
      expect(senior.any((p) => p.maxAge != null && p.maxAge! < 70), isFalse);
    });

    test('성향마다 순위가 다르다: 추천 비율이 큰 종류부터', () {
      final neutral = Profile(age: 30, type: RiskType.neutral);
      final active = Profile(age: 30, type: RiskType.active);
      final aggressive = Profile(age: 30, type: RiskType.aggressive);
      final n = Recommender.recommend(mockProducts, neutral);
      final a = Recommender.recommend(mockProducts, active);
      final g = Recommender.recommend(mockProducts, aggressive);

      // 위험중립형(예금·적금 50%)은 예금·적금이 1위, 적극(ETF 40%)·공격(ETF 40%)은 ETF가 1위
      expect(n.first.kind.isSaving, isTrue);
      expect(a.first.kind, ProductKind.etf);
      expect(g.first.kind, ProductKind.etf);
      expect(n.map((p) => p.id), isNot(orderedEquals(a.map((p) => p.id))));

      // 위험중립형: ETF(30%)가 채권형(20%)보다 먼저
      int at(List<Product> l, ProductKind k) => l.indexWhere((p) => p.kind == k);
      expect(at(n, ProductKind.etf), lessThan(at(n, ProductKind.bond)));
      // 적극투자형: 주식(20%)이 채권형(10%)보다 먼저
      expect(at(a, ProductKind.stock), lessThan(at(a, ProductKind.bond)));
      // 공격투자형: 예금·적금(20%)이 코인(10%)보다 먼저
      expect(g.indexWhere((p) => p.kind.isSaving),
          lessThan(at(g, ProductKind.crypto)));
    });

    test('예금·적금은 세후 금리 + 금리 상승 보너스가 높은 순서다', () {
      final list = Recommender.recommend(mockProducts, youngStable)
          .where((p) => p.kind != ProductKind.parking)
          .toList();
      for (var i = 1; i < list.length; i++) {
        expect(
          Recommender.rankScore(list[i - 1], youngStable) >=
              Recommender.rankScore(list[i], youngStable),
          isTrue,
        );
      }
    });

    test('최근 금리가 오른 상품은 조금 낮아도 앞으로 (예시 기록: d1 3.0→3.3%)', () {
      final d1 = mockProducts.firstWhere((p) => p.id == 'd1');
      final d2 = mockProducts.firstWhere((p) => p.id == 'd2');
      expect(Recommender.recentRise(d1), closeTo(0.3, 1e-9));
      expect(Recommender.recentRise(d2), 0);
      expect(Recommender.afterTaxRate(d1, youngStable),
          lessThan(Recommender.afterTaxRate(d2, youngStable)));
      final list = Recommender.recommend(mockProducts, youngStable);
      expect(list.indexOf(d1), lessThan(list.indexOf(d2)));
      expect(Recommender.reason(d1, youngStable), contains('0.3%p 올라 순위를 올렸어요'));
    });

    test('금리가 많이 올라도 보너스는 0.3%p까지라 훨씬 좋은 상품은 못 앞지른다', () {
      const jumpy = Product(
        id: 'j',
        name: '급등 예금',
        provider: '가',
        kind: ProductKind.deposit,
        risk: 1,
        rate: 3.0,
        summary: '',
        rateHistory: [RatePoint('2026-10-01', 1.0), RatePoint('2026-12-01', 3.0)],
      );
      const steady = Product(
        id: 'k',
        name: '높은 예금',
        provider: '나',
        kind: ProductKind.deposit,
        risk: 1,
        rate: 4.0,
        summary: '',
      );
      expect(Recommender.riseBonus(jumpy), Recommender.maxRiseBonus);
      final list = Recommender.recommend([jumpy, steady], youngStable);
      expect(list.first.id, 'k');
    });

    test('내린 상품은 깎지 않고, 6개월보다 오래된 기록은 보지 않는다', () {
      const p = Product(
        id: 'o',
        name: '옛 예금',
        provider: '가',
        kind: ProductKind.deposit,
        risk: 1,
        rate: 3.0,
        summary: '',
        rateHistory: [
          RatePoint('2025-01-01', 1.0),
          RatePoint('2026-09-01', 3.2),
          RatePoint('2026-12-01', 3.0),
        ],
      );
      expect(Recommender.recentRise(p), closeTo(-0.2, 1e-9));
      expect(Recommender.riseBonus(p), 0);
    });

    test("'가장 유리해요'는 순위가 아니라 세후 금리 1등", () {
      final list = Recommender.recommend(mockProducts, youngStable);
      final best = Recommender.bestSaving(list, youngStable)!;
      for (final p in list.where((p) => p.kind.isSaving)) {
        expect(Recommender.afterTaxRate(best, youngStable),
            greaterThanOrEqualTo(Recommender.afterTaxRate(p, youngStable)));
      }
    });

    test('금리가 높은 이유: 우대·첫 거래·한 달 한도·적금 이자·나이', () {
      final s2 = mockProducts.firstWhere((p) => p.id == 's2');
      expect(Recommender.looksHigh(s2), isTrue);
      final reasons = Recommender.highRateReasons(s2, youngStable).join('\n');
      expect(reasons, contains('우대 조건을 모두 채워야 최대 연 4.6%예요. 기본은 연 3.6%예요'));
      expect(reasons, contains('처음 거래해야 받는 우대금리'));
      expect(reasons, contains('한 달 50만 원까지만'));
      expect(reasons, contains('예금보다 이자가 절반쯤'));
      expect(reasons, contains('만 34세 이하만'));
      expect(Recommender.highRateShort(s2),
          '금리가 높은 이유: 우대 +1%p 포함 · 한 달 50만 원까지 · 첫 거래 · 12개월');
      expect(Recommender.highRateShort(s2, easy: true), startsWith('이자가 높은 까닭: 조건 채워야 +1%'));
    });

    test('한 달 한도까지 넣은 이자를 알려 준다 (30만 원, 최대 15%)', () {
      const p = Product(
        id: 'pink',
        name: '배구 적금',
        provider: '가',
        kind: ProductKind.savings,
        risk: 1,
        rate: 15,
        baseRate: 4,
        maxMonthly: 300000,
        summary: '',
        saleLimits: ['판매기간: 26.10.23 ~ 27.02.16'],
      );
      // 30만 원 × 12개월, 15% 단리: 세전 292,500원, 세후 247,455원
      expect(Recommender.highRateReasons(p, youngStable).join(),
          contains('12개월 이자는 세후 247,455원'));
      expect(Recommender.highRateShort(p), contains('판매 한정'));
    });

    test('비상금이 석 달 치가 안 되면 파킹통장을 맨 앞에, 있으면 빼고', () {
      final noEmergency = diagnose(25, {
        'purpose': 1, 'period': 1, 'loss': 1, 'experience': 1, 'emergency': 0, 'share': 1,
      });
      final hasEmergency = diagnose(25, {
        'purpose': 1, 'period': 1, 'loss': 1, 'experience': 1, 'emergency': 2, 'share': 1,
      });
      final a = Recommender.recommend(mockProducts, noEmergency);
      final b = Recommender.recommend(mockProducts, hasEmergency);
      expect(a.first.kind, ProductKind.parking);
      expect(a.take(2).every((p) => p.kind == ProductKind.parking), isTrue);
      expect(b.any((p) => p.kind == ProductKind.parking), isFalse);
      // '가장 유리해요'는 파킹통장이 아닌 예금·적금 중에서
      expect(Recommender.bestSaving(a, noEmergency)!.kind, isNot(ProductKind.parking));
      expect(Recommender.reason(a.first, noEmergency), contains('파킹통장을 먼저 권해요'));
    });

    test('파킹통장은 기본 금리 순으로 3개까지만', () {
      final noEmergency = diagnose(25, {
        'purpose': 1, 'period': 1, 'loss': 1, 'experience': 1, 'emergency': 0, 'share': 1,
      });
      Product pk(String id, double base, double max) => Product(
            id: id,
            name: id,
            provider: '가',
            kind: ProductKind.parking,
            risk: 1,
            rate: max,
            baseRate: base,
            summary: '',
          );
      final list = Recommender.recommend([
        pk('a', 1.0, 7.0), // 최고 금리는 높지만 기본은 낮음
        pk('b', 2.5, 2.5),
        pk('c', 1.8, 2.7),
        pk('d', 1.5, 3.0),
      ], noEmergency);
      expect(list.map((p) => p.id), ['b', 'c', 'd']);
    });

    test('파킹통장 금리가 높은 이유: 한도까지만, 금리 수시 변경', () {
      final p1 = mockProducts.firstWhere((p) => p.id == 'p1');
      expect(Recommender.highRateShort(p1), '금리가 높은 이유: 500만 원까지만 · 금리 수시 변경');
      expect(Recommender.highRateReasons(p1, youngStable).first,
          '500만 원까지만 연 3%예요. 넘는 돈은 금리가 낮아요');
    });

    test('최대·기본·우대 금리', () {
      final s2 = mockProducts.firstWhere((p) => p.id == 's2');
      expect(s2.bonusRate, 1.0);
      expect(Recommender.rateText(s2, youngStable), '최대 연 4.6% (기본 3.6%)');
      expect(Recommender.taxText(s2, youngStable), startsWith('세후 최대 연 '));
    });
  });

  test('1,000만 원 연 3.3% 12개월 예금: 세금 15.4%를 뗀 이자', () {
    final deposit = mockProducts.firstWhere((p) => p.id == 'd1');
    final i = Recommender.interest(deposit, 10000000, youngStable);
    expect(i.gross, 330000);
    expect(i.tax, 50820);
    expect(i.net, 279180);
  });

  test('나쁜 해 어림값은 위험 등급이 높을수록 크고, 예금은 0이다', () {
    final drops = [for (var r = 1; r <= 5; r++) Recommender.badYearDrop(
        mockProducts.firstWhere((p) => p.risk == r))];
    expect(drops.first, 0);
    for (var i = 1; i < drops.length; i++) {
      expect(drops[i], greaterThan(drops[i - 1]));
    }
  });
}
