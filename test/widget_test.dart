import 'package:donworry/logic/survey.dart';
import 'package:donworry/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  testWidgets('시작하기를 누르면 나이 질문이 나온다', (tester) async {
    await tester.pumpWidget(const DonWorryApp());
    await tester.pumpAndSettle();

    expect(findText('시작하기'), findsOneWidget);
    await tester.tap(findText('시작하기'));
    await tester.pumpAndSettle();

    expect(findText('나이를 알려 주세요'), findsOneWidget);
  });

  testWidgets('나이가 19세 미만이면 쉬운 말로 알려 준다', (tester) async {
    await tester.pumpWidget(const DonWorryApp());
    await tester.pumpAndSettle();
    await tester.tap(findText('시작하기'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '15');
    await tester.pump();
    await tester.tap(findText('다음'));
    await tester.pumpAndSettle();

    expect(findText('만 19세부터 이용할 수 있어요'), findsOneWidget);
  });

  testWidgets('답을 고르면 잠깐 뒤 다음 질문으로 넘어간다', (tester) async {
    await tester.pumpWidget(const DonWorryApp());
    await tester.pumpAndSettle();
    await tester.tap(findText('시작하기'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '30');
    await tester.pump();
    await tester.tap(findText('다음'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tester.tap(findText(surveyQuestions[0].options[1].label));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(findText(surveyQuestions[1].title), findsOneWidget);
  });

  testWidgets('스크린리더를 쓰는 중이면 답을 골라도 자동으로 넘기지 않는다', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(const DonWorryApp());
    await tester.pumpAndSettle();
    await tester.tap(findText('시작하기'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '30');
    await tester.pump();
    await tester.tap(findText('다음'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tester.tap(findText(surveyQuestions[0].options[1].label));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(findText(surveyQuestions[0].title), findsOneWidget);

    await tester.tap(findText('다음'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(findText(surveyQuestions[1].title), findsOneWidget);
  });
}
