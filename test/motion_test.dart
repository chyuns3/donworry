import 'package:donworry/app/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 동작 줄이기: Android(disableAnimations)와 iOS(reduceMotion) 신호를 모두 존중하는지
void main() {
  Future<Duration> durationUnder(WidgetTester tester, {bool disable = false}) async {
    late Duration d;
    await tester.pumpWidget(MediaQuery(
      data: MediaQueryData(disableAnimations: disable),
      child: Builder(builder: (context) {
        d = Motion.of(context, Motion.base);
        return const SizedBox();
      }),
    ));
    return d;
  }

  testWidgets('아무 설정도 없으면 원래 길이', (tester) async {
    expect(await durationUnder(tester), Motion.base);
  });

  testWidgets("Android '애니메이션 삭제'(disableAnimations)면 0", (tester) async {
    expect(await durationUnder(tester, disable: true), Duration.zero);
  });

  testWidgets("iOS '동작 줄이기'(reduceMotion만 켜짐)도 0", (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    expect(await durationUnder(tester), Duration.zero);
  });
}
