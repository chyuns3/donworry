import 'package:donworry/widgets/piggy_bank.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child, {bool reduce = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: child,
      ),
    );

Finder _svg(String name) => find.byWidgetPredicate((w) =>
    w is SvgPicture && (w.bytesLoader as SvgAssetLoader).assetName == 'assets/illust/$name.svg');

/// 그려진 원화 동전 수 (네 각도 모두)
int _coins() => ['coin_front', 'coin_tilt', 'coin_flat', 'coin_side']
    .map((n) => _svg(n).evaluate().length)
    .fold(0, (a, b) => a + b);

void main() {
  testWidgets('단계별 동전: 1단계 0개, 2단계 몇 개, 3단계는 쌓이고 둘레에도', (tester) async {
    final counts = <int>[];
    for (final step in [0, 1, 2]) {
      await tester.pumpWidget(_app(Center(child: PiggyBank(key: ValueKey(step), step: step)), reduce: true));
      counts.add(_coins());
    }
    expect(counts, [
      0,
      PiggyBank.inside[1].length,
      PiggyBank.inside[2].length + PiggyBank.around.length,
    ]);
  });

  testWidgets('여러 각도의 동전을 섞어 쓴다', (tester) async {
    await tester.pumpWidget(_app(const Center(child: PiggyBank(step: 2)), reduce: true));
    for (final n in ['coin_front', 'coin_tilt', 'coin_flat', 'coin_side']) {
      expect(_svg(n), findsWidgets, reason: n);
    }
  });

  testWidgets('동전 하나가 입구로 들어간 뒤 사라진다', (tester) async {
    await tester.pumpWidget(_app(const Center(child: PiggyBank(step: 0))));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_coins(), 1);
    await tester.pumpAndSettle();
    expect(_coins(), 0);
  });

  testWidgets('단계가 높을수록 저금통이 크고, 지난 단계 크기에서 부드럽게 커진다', (tester) async {
    double bodyWidth() => tester.getRect(_svg('piggy_back')).width;

    await tester.pumpWidget(_app(const Center(child: PiggyBank(key: ValueKey(0), step: 0)), reduce: true));
    final small = bodyWidth();
    await tester.pumpWidget(_app(const Center(child: PiggyBank(key: ValueKey(2), step: 2)), reduce: true));
    final big = bodyWidth();
    expect(big, greaterThan(small));

    // 움직임이 있으면: 처음엔 지난 단계(2단계) 크기 → 중간 → 3단계 크기
    await tester.pumpWidget(_app(const Center(child: PiggyBank(key: ValueKey('a'), step: 2))));
    final start = bodyWidth();
    await tester.pump(const Duration(milliseconds: 1000));
    final middle = bodyWidth();
    await tester.pumpAndSettle();
    expect(start, lessThan(big));
    expect(middle, greaterThan(start));
    expect(bodyWidth(), closeTo(big, 0.01));
  });

  Future<double> coinShiftWhileScrolling(WidgetTester tester, {required bool reduce}) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(
      ListView(children: const [
        SizedBox(height: 200),
        Center(child: PiggyBank(step: 2)),
        SizedBox(height: 2000),
      ]),
      reduce: reduce,
    ));
    await tester.pumpAndSettle();
    // 저금통 기준으로 동전 하나가 어디 있는지
    Offset relative() =>
        tester.getCenter(_svg('coin_side').first) - tester.getTopLeft(_svg('piggy_back'));
    final rest = relative();
    var most = 0.0;
    final gesture = await tester.startGesture(const Offset(200, 500));
    for (var i = 0; i < 6; i++) {
      await gesture.moveBy(const Offset(0, -30));
      await tester.pump(const Duration(milliseconds: 16));
      most = [most, (relative() - rest).distance].reduce((a, b) => a > b ? a : b);
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect((relative() - rest).distance, lessThan(0.01), reason: '멈추면 제자리로');
    return most;
  }

  testWidgets('화면을 움직이면 안의 동전이 출렁였다 제자리로 돌아온다', (tester) async {
    expect(await coinShiftWhileScrolling(tester, reduce: false), greaterThan(0.5));
  });

  testWidgets('동작 줄이기면 스크롤해도 동전이 움직이지 않는다', (tester) async {
    expect(await coinShiftWhileScrolling(tester, reduce: true), lessThan(0.01));
  });
}
