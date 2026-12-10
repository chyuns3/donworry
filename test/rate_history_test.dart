import 'package:donworry/app/easy.dart';
import 'package:donworry/data/mock_products.dart';
import 'package:donworry/models/product.dart';
import 'package:donworry/models/profile.dart';
import 'package:donworry/models/risk.dart';
import 'package:donworry/widgets/rate_history_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

const young = Profile(age: 25, type: RiskType.stable);

Future<void> show(WidgetTester tester, Product p, {bool easy = false}) async {
  tester.view.physicalSize = const Size(360 * 3, 740 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.25)),
        child: EasyMode(
          enabled: easy,
          child: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                RateHistoryCard(key: ValueKey(easy), product: p, profile: young, isSample: true),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final d1 = mockProducts.firstWhere((p) => p.id == 'd1');

  testWidgets('누르면 차트와 변화 요약이 열린다 (작은 화면, 큰 글씨, 쉬운 말)', (tester) async {
    for (final easy in [false, true]) {
      await show(tester, d1, easy: easy);
      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      expect(findTextContaining('7월 9일 '), findsOneWidget);
      expect(findTextContaining(easy ? '다른 곳 평균은' : '시중 평균:'), findsWidgets);
      expect(findTextContaining('올랐어요'), findsWidgets);
      expect(findTextContaining(easy ? '지어낸 기록' : '예시 기록'), findsOneWidget);
    }
  });

  testWidgets('기록이 하나뿐이면 언제부터 쌓는지 알려 준다', (tester) async {
    const p = Product(
      id: 'x',
      name: '새 예금',
      provider: '가',
      kind: ProductKind.deposit,
      risk: 1,
      rate: 3,
      summary: '',
      rateHistory: [RatePoint('2026-12-10', 3)],
    );
    await show(tester, p);
    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    expect(findTextContaining('12월 10일부터 금리를 기록하고 있어요'), findsOneWidget);
  });

  testWidgets('상품 기록이 하루뿐이어도 시중 평균이 있으면 차트를 그리고 차이를 알려 준다', (tester) async {
    final p = Product.fromJson({
      'id': 'r',
      'name': '실제 예금',
      'provider': '가',
      'kind': 'deposit',
      'risk': 1,
      'rate': 4.0,
      'rateHistory': [
        {'date': '2026-12-10', 'rate': 4.0},
      ],
      'market': {
        'label': '은행 정기예금(1~2년) 평균',
        'source': '한국은행 경제통계시스템(ECOS)',
        'points': [
          {'date': '2026-09-15', 'rate': 3.58},
          {'date': '2026-10-15', 'rate': 3.77},
        ],
      },
    });
    expect(p.market!.points.length, 2);
    await show(tester, p);
    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    expect(findTextContaining('이날부터 기록 중'), findsOneWidget);
    expect(findTextContaining('시중 평균보다'), findsOneWidget);
    expect(findTextContaining('ECOS'), findsOneWidget);
  });
}
