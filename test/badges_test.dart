import 'package:donworry/app/easy.dart';
import 'package:donworry/data/mock_products.dart';
import 'package:donworry/models/profile.dart';
import 'package:donworry/models/risk.dart';
import 'package:donworry/widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

Widget _wrap(Widget child, {bool easy = false}) => MaterialApp(
      home: EasyMode(
        enabled: easy,
        child: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: child)),
      ),
    );

void main() {
  const young = Profile(age: 25, type: RiskType.neutral);
  const senior = Profile(age: 70, type: RiskType.stable);

  testWidgets('예금은 예금자보호 1억 원, ETF는 보호 안 된다고 보여 준다', (tester) async {
    final deposit = mockProducts.firstWhere((p) => p.id == 'd1');
    final etf = mockProducts.firstWhere((p) => p.id == 'e1');
    await tester.pumpWidget(_wrap(Column(children: [
      ProductBadges(product: deposit, profile: young),
      ProductBadges(product: etf, profile: young),
    ])));
    expect(findText('예금자보호 1억 원'), findsOneWidget);
    expect(findText('예금자보호 안 돼요'), findsOneWidget);
  });

  testWidgets('청년 적금은 나이와 한 달 한도를, 65세 이상은 비과세를 보여 준다', (tester) async {
    final youth = mockProducts.firstWhere((p) => p.id == 's2');
    final deposit = mockProducts.firstWhere((p) => p.id == 'd1');
    await tester.pumpWidget(_wrap(Column(children: [
      ProductBadges(product: youth, profile: young),
      ProductBadges(product: deposit, profile: senior),
    ])));
    expect(findText('만 34세까지 가입'), findsOneWidget);
    expect(findText('한 달 50만 원까지'), findsOneWidget);
    expect(findText('비과세'), findsOneWidget);
  });

  testWidgets('쉬운 말에서는 보호를 풀어서 말한다', (tester) async {
    final deposit = mockProducts.firstWhere((p) => p.id == 'd1');
    await tester.pumpWidget(_wrap(ProductBadges(product: deposit, profile: young), easy: true));
    expect(findText('은행이 망해도 1억 원까지 돌려받아요'), findsOneWidget);
  });
}
