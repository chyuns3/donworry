import 'package:donworry/data/mock_products.dart';
import 'package:donworry/logic/recommender.dart';
import 'package:donworry/models/profile.dart';
import 'package:donworry/models/risk.dart';
import 'package:donworry/data/product_repository.dart';
import 'package:donworry/screens/goal_screen.dart';
import 'package:donworry/viewmodels/product_provider.dart';
import 'package:donworry/viewmodels/profile_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'helpers.dart';

void main() {
  test('역산한 월 납입액으로 넣으면 목표 금액 이상이 모인다', () {
    for (final target in [1000000, 10000000, 33333333, 100000000]) {
      for (final months in [12, 24, 36]) {
        for (final taxFree in [true, false]) {
          final monthly = Recommender.monthlyForGoal(
            target: target,
            months: months,
            rate: 3.9,
            taxFree: taxFree,
          );
          final total = Recommender.savingsInterest(
            monthly: monthly,
            months: months,
            rate: 3.9,
            taxFree: taxFree,
          ).total;
          expect(total, greaterThanOrEqualTo(target));
          // 1,000원 덜 넣으면 모자란다 (너무 많이 넣으라고 하지 않는다)
          final less = Recommender.savingsInterest(
            monthly: monthly - 1000,
            months: months,
            rate: 3.9,
            taxFree: taxFree,
          ).total;
          expect(less, lessThan(target));
        }
      }
    }
  });

  test('12개월 역산은 상품 계산기와 같은 공식이다', () {
    final s1 = mockProducts.firstWhere((p) => p.id == 's1');
    const profile = Profile(age: 30, type: RiskType.stable);
    final a = Recommender.interest(s1, 300000, profile);
    final b = Recommender.savingsInterest(
      monthly: 300000,
      months: 12,
      rate: s1.rate,
      taxFree: false,
    );
    expect(a.total, b.total);
  });

  test('청년 적금 한도(월 50만 원)를 넘으면 다음 적금으로 계산하고 이유를 남긴다', () {
    const young = Profile(age: 25, type: RiskType.stable);
    final small = Recommender.planGoal(mockProducts, young, target: 3000000, months: 12)!;
    expect(small.product.id, 's2');
    expect(small.skipped, isNull);

    final big = Recommender.planGoal(mockProducts, young, target: 10000000, months: 12)!;
    expect(big.product.id, 's1');
    expect(big.skipped!.id, 's2');
    expect(big.overLimit, isFalse);
  });

  test('어느 적금 한도로도 안 되면 알려 준다', () {
    const senior = Profile(age: 70, type: RiskType.stable);
    final plan = Recommender.planGoal(mockProducts, senior, target: 100000000, months: 12)!;
    expect(plan.overLimit, isTrue);
    // 70세는 청년 적금에 가입할 수 없다
    expect(plan.product.id, isNot('s2'));
  });

  testWidgets('65세 비과세로 계산하면 이자 줄에 비과세라고 적는다', (tester) async {
    final provider = ProfileProvider()
      ..diagnose(age: 70, scores: const {'loss': 0, 'emergency': 2});
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: provider),
        ChangeNotifierProvider(
          create: (_) => ProductProvider(MockProductRepository(delay: Duration.zero)),
        ),
      ],
      child: const MaterialApp(home: GoalScreen()),
    ));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(findText('이자 (비과세)'), findsOneWidget);
  });
}
