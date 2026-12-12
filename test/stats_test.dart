import 'package:donworry/app/easy.dart';
import 'package:donworry/data/product_repository.dart';
import 'package:donworry/models/market_stats.dart';
import 'package:donworry/models/product.dart';
import 'package:donworry/screens/stats_screen.dart';
import 'package:donworry/viewmodels/product_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'helpers.dart';

/// db.json stats와 같은 모양 (tools/finlife/stats.mjs가 만든다)
final statsJson = <String, dynamic>{
  'asOf': '2026-12-12',
  'source': '금융감독원 금융상품한눈에 12개월 예금·적금을 돈워리가 직접 계산',
  'n': 676,
  'excludedForKids': 15,
  'groups': [
    {
      'key': 'deposit-020000',
      'label': '은행 예금',
      'n': 39,
      'baseAvg': 3.13,
      'maxAvg': 3.64,
      'bonusAvg': 0.51,
      'bigBonusShare': 0.23,
    },
    {'key': 'savings-030300', 'label': '저축은행 적금', 'n': 0},
  ],
  'all': {'n': 676, 'baseAvg': 3.62, 'maxAvg': 3.91},
  'picked': {'n': 32, 'baseAvg': 3.29, 'maxAvg': 5.83},
  'conditions': {'firstCustomerOnly': 1, 'ageLimited': 66},
  'versusMarket': [
    {
      'key': 'deposit-020000',
      'label': '은행 예금',
      'marketLabel': '은행 정기예금(1~2년) 평균',
      'marketRate': 3.77,
      'marketMonth': '2026-10',
      'n': 39,
      'aboveShare': 0.21,
    },
  ],
  'marketSource': '한국은행 경제통계시스템(ECOS), 신규취급액 기준',
};

class _Repo implements ProductRepository {
  _Repo(this.result);

  final Future<MarketStats?> Function() result;

  @override
  DateTime get asOf => DateTime(2026, 12, 12);

  @override
  bool get isSample => false;

  @override
  String get source => '';

  @override
  Future<List<Product>> fetchProducts() async => const [];

  @override
  Future<MarketStats?> fetchStats() => result();
}

Widget _app(ProductRepository repo, {bool easy = false}) =>
    ChangeNotifierProvider(
      key: ObjectKey(repo),
      create: (_) => ProductProvider(repo),
      child: MaterialApp(
        home: EasyMode(enabled: easy, child: const StatsScreen()),
      ),
    );

void main() {
  test('db.json stats를 읽는다', () {
    final s = MarketStats.fromJson(statsJson);
    expect(s.n, 676);
    expect(s.groups.first.baseAvg, 3.13);
    expect(s.groups.last.maxAvg, isNull);
    expect(s.versusMarket.single.aboveShare, 0.21);
    expect(s.ageLimited, 66);
    expect(outOfTen(0.21), 2);
    expect(outOfTen(0.75), 8);
  });

  test('추천 목록의 기본 금리가 전체보다 낮으면 조건을 확인하라고 한다', () {
    final s = MarketStats.fromJson(statsJson);
    expect(pickedInsight(s), contains('기본 금리는 전체 평균보다 낮아요'));
    final higher = MarketStats.fromJson({
      ...statsJson,
      'picked': {'n': 3, 'baseAvg': 4.0, 'maxAvg': 5.0},
    });
    expect(pickedInsight(higher), '추천 목록은 기본 금리도 전체 평균보다 높아요');
  });

  testWidgets('통계 화면: 권역 막대, 시중 평균 비교, 추천과 전체, 출처', (tester) async {
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(_Repo(() async => MarketStats.fromJson(statsJson))),
    );
    await settle(tester);

    expect(findTextContaining('676개를'), findsOneWidget);
    expect(findText('기본 3.13% · 최대 3.64%'), findsOneWidget);
    expect(findTextContaining('저축은행 적금'), findsNothing); // 상품이 없는 권역은 그리지 않는다
    expect(findText('10개 중 2개'), findsOneWidget);
    expect(findTextContaining('2026년 10월 평균'), findsOneWidget);
    expect(findText('5.83%'), findsOneWidget);
    expect(findTextContaining('66개는 나이 조건'), findsOneWidget);
    expect(findTextContaining('돈워리가 직접 계산'), findsOneWidget);
    expect(findTextContaining('정부 공식 통계가 아니에요'), findsOneWidget);
  });

  testWidgets('쉬운 말 모드에서는 쉬운 낱말로', (tester) async {
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(_Repo(() async => MarketStats.fromJson(statsJson)), easy: true),
    );
    await settle(tester);
    expect(findText('그냥 3.13% · 최대 3.64%'), findsOneWidget);
    expect(findTextContaining('1년짜리 예금·적금 676개를'), findsOneWidget);
  });

  testWidgets('통계가 없으면 빈 상태, 실패하면 다시 불러오기', (tester) async {
    await tester.pumpWidget(_app(_Repo(() async => null)));
    await settle(tester);
    expect(findText('아직 통계가 없어요'), findsOneWidget);

    var calls = 0;
    await tester.pumpWidget(
      _app(
        _Repo(() async {
          calls++;
          if (calls == 1) throw Exception('offline');
          return MarketStats.fromJson(statsJson);
        }),
      ),
    );
    await settle(tester);
    expect(findText('통계를 불러오지 못했어요'), findsOneWidget);
    await tester.tap(findText('다시 불러오기'));
    await settle(tester);
    expect(findTextContaining('676개를'), findsOneWidget);
  });

  testWidgets('작은 화면 + 쉬운 말·큰 글씨에서도 넘치는 글자가 없다', (tester) async {
    tester.view.physicalSize = const Size(360 * 3, 740 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 740),
          textScaler: TextScaler.linear(1.3),
        ),
        child: _app(
          _Repo(() async => MarketStats.fromJson(statsJson)),
          easy: true,
        ),
      ),
    );
    await settle(tester);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -1500));
    await settle(tester);
    expect(tester.takeException(), isNull);
  });
}
