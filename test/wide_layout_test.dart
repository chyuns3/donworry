import 'package:donworry/data/product_repository.dart';
import 'package:donworry/main.dart';
import 'package:donworry/screens/start_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 앱 화면이 얼마나 넓게 그려지는지 (시작 화면의 너비)
Future<double> appWidth(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(DonWorryApp(repository: MockProductRepository(delay: Duration.zero)));
  await tester.pumpAndSettle();
  return tester.getSize(find.byType(StartScreen)).width;
}

void main() {
  testWidgets('세로 화면은 휴대폰 너비보다 넓어도 꽉 채운다 (에뮬레이터 세로 모드)', (tester) async {
    expect(await appWidth(tester, const Size(600, 1000)), 600);
  });

  testWidgets('가로로 긴 화면(PC 웹)은 휴대폰 너비로 가운데에', (tester) async {
    expect(await appWidth(tester, const Size(1400, 800)), phoneMaxWidth);
  });

  testWidgets('작은 휴대폰은 그대로 꽉 채운다', (tester) async {
    expect(await appWidth(tester, const Size(360, 740)), 360);
  });
}
