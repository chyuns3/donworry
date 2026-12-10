import 'package:donworry/data/mock_products.dart';
import 'package:donworry/logic/browse.dart';
import 'package:donworry/logic/recommender.dart';
import 'package:donworry/models/product.dart';
import 'package:donworry/models/profile.dart';
import 'package:flutter_test/flutter_test.dart';

Profile diagnose(int age, Map<String, int> scores) {
  final d = Recommender.diagnose(age: age, scores: scores);
  return Profile(age: age, type: d.type, notes: d.notes, scores: scores);
}

void main() {
  // 비상금 없음 · 안정형 / 비상금 넉넉 · 위험중립형
  final noEmergency = diagnose(25, {
    'purpose': 1, 'period': 1, 'loss': 0, 'experience': 0, 'emergency': 0, 'share': 1,
  });
  final neutral = diagnose(30, {
    'purpose': 2, 'period': 2, 'loss': 1, 'experience': 1, 'emergency': 2, 'share': 1,
  });

  group('처음 선택은 설문으로', () {
    test('비상금이 없으면 입출금, 안정형이면 고위험은 끔', () {
      expect(noEmergency.type.level, 1);
      expect(Browse.defaults(noEmergency),
          {ProductFilter.deposit, ProductFilter.savings, ProductFilter.parking});
    });

    test('비상금이 있으면 입출금은 끄고, 투자 비율이 있는 성향이면 고위험을 켬', () {
      expect(neutral.type.level, greaterThanOrEqualTo(2));
      expect(Browse.defaults(neutral),
          {ProductFilter.deposit, ProductFilter.savings, ProductFilter.invest});
    });
  });

  group('분류별 보기', () {
    test('고른 분류만 나온다', () {
      final onlySavings = Browse.list(mockProducts, neutral, {ProductFilter.savings});
      expect(onlySavings.every((p) => p.kind == ProductKind.savings), isTrue);
      expect(onlySavings, isNotEmpty);
    });

    test('전체보기가 아니면 성향보다 위험한 상품은 나오지 않는다 (적합성 원칙)', () {
      final list = Browse.list(mockProducts, neutral, ProductFilter.values.toSet());
      expect(list.where((p) => p.risk > neutral.type.level), isEmpty);
    });

    test('전체보기면 맞는 상품 뒤에 성향보다 위험한 상품이 붙는다', () {
      final list = Browse.list(mockProducts, neutral, const {}, showAll: true);
      final firstAbove = list.indexWhere((p) => Recommender.aboveProfile(p, neutral));
      expect(firstAbove, greaterThan(0));
      expect(list.skip(firstAbove).every((p) => Recommender.aboveProfile(p, neutral)), isTrue);
      expect(list.any((p) => p.kind == ProductKind.crypto), isTrue);
      // 나이 때문에 가입할 수 없는 상품은 전체보기에도 없다 (30세 → 60세 이상 예금 빼기)
      expect(list.any((p) => p.id == 'd3'), isFalse);
    });
  });

  test('묶음이 한 번씩만 이어진다 (파킹 → 예금·적금/투자 → 성향보다 위험)', () {
    final active = diagnose(30, {
      'purpose': 3, 'period': 2, 'loss': 2, 'experience': 2, 'emergency': 2, 'share': 2,
    });
    final list = Browse.list(mockProducts, active, ProductFilter.values.toSet(), showAll: true);
    final sections = <String>[];
    for (final p in list) {
      final s = Browse.section(p, active);
      if (sections.isEmpty || sections.last != s) sections.add(s);
    }
    expect(sections.toSet().length, sections.length, reason: '$sections');
  });

  group('검색', () {
    List<String> ids(String q, [Profile? p]) =>
        Browse.search(mockProducts, q, p ?? neutral).map((e) => e.id).toList();

    test('은행 이름 (띄어쓰기 무시)', () {
      expect(ids('한빛'), containsAll(['d1', 's2', 'p2']));
      expect(ids('한빛 은행'), containsAll(['d1', 's2', 'p2']));
    });

    test('상품 종류: 적금 · 예금 · 입출금(파킹) · 코인', () {
      expect(ids('적금').toSet(), {'s1', 's2'});
      expect(ids('파킹').toSet(), {'p1', 'p2'});
      expect(ids('입출금').toSet(), {'p1', 'p2'});
      expect(ids('코인'), ['c1']);
      expect(ids('예금'), containsAll(['d1', 'd2', 'd3']));
    });

    test('상품 이름, 낱말 여러 개는 모두 맞아야', () {
      expect(ids('응원적금'), ['s2']);
      expect(ids('한빛 적금'), ['s2']);
      expect(ids('s&p500'), ['e2']);
      expect(ids('없는상품이름'), isEmpty);
      expect(ids('   '), isEmpty);
    });

    test('맞는 상품 → 성향보다 위험 → 가입할 수 없는 순서', () {
      final list = Browse.search(mockProducts, '예시자산운용', neutral);
      final firstAbove = list.indexWhere((p) => Recommender.aboveProfile(p, neutral));
      expect(list.take(firstAbove).every((p) => !Recommender.aboveProfile(p, neutral)), isTrue);
      final deposits = Browse.search(mockProducts, '예금', neutral);
      expect(deposits.last.id, 'd3'); // 60세 이상만 → 맨 뒤
    });
  });
}
