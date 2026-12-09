import 'package:donworry/logic/fraud.dart';
import 'package:donworry/screens/fraud_check_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  test('들은 말 개수로 의심 정도를 정한다', () {
    expect(FraudCheck.judge(0), FraudLevel.clear);
    expect(FraudCheck.judge(1), FraudLevel.caution);
    expect(FraudCheck.judge(3), FraudLevel.danger);
  });

  test('사기 신호 id는 겹치지 않는다', () {
    final ids = fraudSignals.map((s) => s.id).toSet();
    expect(ids.length, fraudSignals.length);
  });

  testWidgets('두 개를 고르면 사기 가능성이 크다고 알려 주고 1332를 보여 준다', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FraudCheckScreen()));
    await tester.pump(const Duration(seconds: 1));

    expect(findText('들은 말이 없어요'), findsOneWidget);
    await tester.tap(findText(fraudSignals[0].text));
    await tester.tap(findText(fraudSignals[1].text));
    await tester.pumpAndSettle();
    expect(findText('2개 골랐어요 · 확인하기'), findsOneWidget);

    await tester.tap(findText('2개 골랐어요 · 확인하기'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(findText('사기일 가능성이 커요'), findsOneWidget);
    await tester.scrollUntilVisible(findText('1332'), 200);
    expect(findText('1332'), findsOneWidget);
  });
}
