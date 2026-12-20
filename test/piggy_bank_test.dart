import 'package:donworry/widgets/piggy_bank.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(int step, {bool reduce = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: Center(child: PiggyBank(step: step)),
      ),
    );

/// 그려진 원화 동전 수 (저금통 그림 두 겹은 뺀다)
int _coins(WidgetTester tester) => find.byType(SvgPicture).evaluate().length - 2;

void main() {
  testWidgets('단계별 동전: 1단계 0개, 2단계 몇 개, 3단계는 가득 + 둘레에도', (tester) async {
    final counts = <int>[];
    for (final step in [0, 1, 2]) {
      await tester.pumpWidget(_app(step, reduce: true));
      counts.add(_coins(tester));
    }
    expect(counts[0], 0);
    expect(counts[1], PiggyBank.inside[1].length);
    expect(counts[2], PiggyBank.inside[2].length + PiggyBank.around.length);
    expect(counts[1], lessThan(counts[2]));
  });

  testWidgets('동전 하나가 입구로 들어간 뒤 사라진다', (tester) async {
    await tester.pumpWidget(_app(0));
    await tester.pump(const Duration(milliseconds: 300));
    // 1단계라 안은 비어 있고, 떨어지는 동전 하나만
    expect(_coins(tester), 1);
    await tester.pumpAndSettle();
    expect(_coins(tester), 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('동작 줄이기면 떨어지는 동전 없이 바로 다 보인다', (tester) async {
    await tester.pumpWidget(_app(1, reduce: true));
    expect(_coins(tester), PiggyBank.inside[1].length);
    await tester.pump(const Duration(milliseconds: 300));
    expect(_coins(tester), PiggyBank.inside[1].length);
  });
}
