import 'package:donworry/data/mock_products.dart';
import 'package:donworry/logic/recommender.dart';
import 'package:donworry/models/product.dart';
import 'package:donworry/models/profile.dart';
import 'package:donworry/models/risk.dart';
import 'package:flutter_test/flutter_test.dart';

/// docs/goal.md 성공 기준: 페르소나 3명에게 성향보다 위험한 상품이 추천되는 경우 0건
Profile diagnose(int age, Map<String, int> scores) {
  final d = Recommender.diagnose(age: age, scores: scores);
  return Profile(age: age, type: d.type, notes: d.notes);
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

    test('예금·적금은 세후 금리가 높은 순서다', () {
      final list = Recommender.recommend(mockProducts, youngStable);
      for (var i = 1; i < list.length; i++) {
        expect(
          Recommender.afterTaxRate(list[i - 1], youngStable) >=
              Recommender.afterTaxRate(list[i], youngStable),
          isTrue,
        );
      }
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
