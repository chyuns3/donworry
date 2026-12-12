import 'package:donworry/data/local_store.dart';
import 'package:donworry/data/mock_products.dart';
import 'package:donworry/logic/browse.dart';
import 'package:donworry/logic/recommender.dart';
import 'package:donworry/models/product.dart';
import 'package:donworry/models/profile.dart';
import 'package:donworry/screens/compare_screen.dart';
import 'package:donworry/viewmodels/browse_provider.dart';
import 'package:donworry/viewmodels/profile_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

Profile diagnose(int age, Map<String, int> scores) {
  final d = Recommender.diagnose(age: age, scores: scores);
  return Profile(age: age, type: d.type, notes: d.notes, scores: scores);
}

Product saving(String id, double rate, double? base, {int? maxMonthly}) => Product(
      id: id,
      name: '적금 $id',
      provider: '가은행',
      kind: ProductKind.savings,
      risk: 1,
      rate: rate,
      baseRate: base,
      maxMonthly: maxMonthly,
      summary: '',
    );

void main() {
  final neutral = diagnose(30, {
    'purpose': 2, 'period': 2, 'loss': 1, 'experience': 1, 'emergency': 2, 'share': 1,
  });
  final stable = diagnose(25, {
    'purpose': 1, 'period': 1, 'loss': 0, 'experience': 0, 'emergency': 0, 'share': 1,
  });

  group('순서', () {
    final list = [saving('a', 8, 2), saving('b', 5, 4.5), saving('c', 6, null)];

    test('최대 금리순', () {
      final r = Browse.list(list, neutral, {ProductFilter.savings}, sort: ProductSort.maxRate);
      expect(r.map((p) => p.id), ['a', 'c', 'b']);
    });

    test('기본 금리순: 기본 금리가 없으면 금리 그대로', () {
      final r = Browse.list(list, neutral, {ProductFilter.savings}, sort: ProductSort.baseRate);
      expect(r.map((p) => p.id), ['c', 'b', 'a']);
    });

    test('금리순이어도 성향보다 위험한 상품은 나오지 않는다', () {
      final r = Browse.list(mockProducts, stable, ProductFilter.values.toSet(),
          sort: ProductSort.maxRate);
      expect(r.where((p) => Recommender.aboveProfile(p, stable)), isEmpty);
    });
  });

  group('고른 분류·순서 기억', () {
    test('저장한 선택을 되살리고, 진단 답이 바뀌면 처음 선택으로', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await LocalStore.open();
      final a = BrowseProvider(store: store)..syncTo(neutral);
      expect(a.filters, Browse.defaults(neutral));
      a.setFilters({ProductFilter.savings});
      a.setSort(ProductSort.baseRate);

      // 앱을 다시 연 것처럼 새로 만든다
      final b = BrowseProvider(store: store)..syncTo(neutral);
      expect(b.filters, {ProductFilter.savings});
      expect(b.sort, ProductSort.baseRate);

      // 다시 진단해서 답이 바뀌면 설문 기본값
      final c = BrowseProvider(store: store)..syncTo(stable);
      expect(c.filters, Browse.defaults(stable));
      expect(c.sort, ProductSort.recommend);

      // 처음부터 다시 하기는 저장도 지운다
      await store.clear();
      expect(store.readBrowse(), isNull);
    });
  });

  test('쉬운 말 한 줄: 받는 돈으로, 투자 상품은 없음', () {
    final s = saving('s', 12, 2, maxMonthly: 50000);
    expect(Recommender.easyGain(s, neutral), startsWith('한 달 5만 원씩 1년 넣으면 세금 떼고 이자 '));
    const d = Product(
        id: 'd', name: '예금', provider: '가', kind: ProductKind.deposit, risk: 1, rate: 3, summary: '');
    // 100만 원 × 3% = 30,000원, 세금 15.4% 떼면 25,380원
    expect(Recommender.easyGain(d, neutral), '100만 원 넣으면 1년 뒤 세금 떼고 이자 25,380원');
    // 이 금리를 주는 한도가 50만 원이면 50만 원으로 계산
    const capped = Product(
        id: 'p', name: '통장', provider: '가', kind: ProductKind.parking, risk: 1, rate: 7,
        rateUpTo: 500000, summary: '');
    expect(Recommender.easyGain(capped, neutral), startsWith('50만 원 넣으면 1년 뒤'));
    final etf = mockProducts.firstWhere((p) => !p.kind.isSaving);
    expect(Recommender.easyGain(etf, neutral), isNull);
  });

  test('비교 후보: 같은 분류, 자기 자신은 빼고', () {
    final s = mockProducts.firstWhere((p) => p.kind == ProductKind.savings);
    final c = compareCandidates(mockProducts, s, neutral);
    expect(c, isNotEmpty);
    expect(c.every((p) => p.kind == ProductKind.savings && p != s), isTrue);
  });

  testWidgets('비교 화면: 같은 금액으로 이자를 계산하고 더 나은 쪽을 보여 준다', (tester) async {
    final profile = ProfileProvider()
      ..diagnose(age: 30, scores: {
        'purpose': 1, 'period': 1, 'loss': 0, 'experience': 0, 'emergency': 2, 'share': 1,
      });
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: profile,
      child: MaterialApp(
        home: CompareScreen(
          left: saving('a', 8, 2, maxMonthly: 300000),
          right: saving('b', 5, 4.5),
        ),
      ),
    ));
    expect(findText('상품 비교'), findsOneWidget);
    expect(findText('연 8%'), findsOneWidget);
    expect(findText('연 4.5%'), findsOneWidget);
    // 두 상품 모두 한 달 10만 원(두 한도와 10만 원 중 작은 값)으로
    expect(findTextContaining('한 달 10만 원씩'), findsOneWidget);
    expect(findText('30만 원'), findsOneWidget);
    expect(findText('없음'), findsOneWidget);
    // 맨 위 요약: 이자가 더 많은 쪽, 그리고 기본 금리는 반대쪽이 높으니 그 이야기도
    expect(findTextContaining('적금 a 쪽이 이자를'), findsOneWidget);
    expect(findTextContaining('우대 조건을 못 채우면 적금 b 쪽이 더 나아요'), findsOneWidget);
  });
}
