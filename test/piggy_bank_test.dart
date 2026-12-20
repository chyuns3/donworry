import 'package:donworry/widgets/piggy_bank.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(double level, {bool reduce = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: Center(child: PiggyBank(level: level)),
      ),
    );

/// 동전 층을 자르는 위치 (그림 높이에 대한 비율)
double _clipTop(WidgetTester tester) {
  final clip = tester.widget<ClipRect>(find.descendant(
    of: find.byType(PiggyBank),
    matching: find.byType(ClipRect),
  ));
  final rect = clip.clipper!.getClip(const Size(200, 170));
  return rect.top;
}

void main() {
  testWidgets('동전이 떨어진 뒤 단계만큼 차오른다', (tester) async {
    await tester.pumpWidget(_app(2 / 3));
    await tester.pump(const Duration(milliseconds: 100));
    // 저금통 세 겹 + 떨어지는 동전
    expect(find.byType(SvgPicture), findsNWidgets(4));
    await tester.pumpAndSettle();
    expect(find.byType(SvgPicture), findsNWidgets(3));
    // 2/3단계: 몸(41~145) 아래에서 2/3까지
    expect(_clipTop(tester), closeTo(145 - 104 * 2 / 3, 0.01));
  });

  testWidgets('단계가 높을수록 더 많이 찬다', (tester) async {
    await tester.pumpWidget(_app(1 / 3));
    await tester.pumpAndSettle();
    final low = _clipTop(tester);
    await tester.pumpWidget(_app(1));
    await tester.pumpAndSettle();
    expect(_clipTop(tester), lessThan(low));
    expect(_clipTop(tester), closeTo(41, 0.01));
  });

  testWidgets('동작 줄이기면 동전이 떨어지지 않고 찬 모습만 바로', (tester) async {
    await tester.pumpWidget(_app(1 / 3, reduce: true));
    expect(find.byType(SvgPicture), findsNWidgets(3));
    expect(_clipTop(tester), closeTo(145 - 104 / 3, 0.01));
  });
}
