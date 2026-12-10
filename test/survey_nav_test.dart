import 'package:donworry/data/product_repository.dart';
import 'package:donworry/logic/survey.dart';
import 'package:donworry/main.dart';
import 'package:donworry/screens/home_shell.dart';
import 'package:donworry/screens/survey_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

Future<void> startSurvey(WidgetTester tester) async {
  await tester.pumpWidget(
    DonWorryApp(repository: MockProductRepository(delay: Duration.zero)),
  );
  await settle(tester);
  await tapText(tester, '시작하기');
  await tester.enterText(find.byType(TextFormField), '30');
  await tester.pump();
  await tapText(tester, '다음');
}

void main() {
  testWidgets('선택 질문에서는 아래에 \'이전\'만 있고, 누르면 한 질문 뒤로 간다', (tester) async {
    await startSurvey(tester);
    expect(findText(surveyQuestions[0].title), findsOneWidget);
    expect(findText('다음'), findsNothing);

    await tapText(tester, '이전');
    expect(findText('나이를 알려 주세요'), findsOneWidget);
  });

  testWidgets('마지막 질문에는 \'이전\'과 \'결과 보기\'가 함께 있다', (tester) async {
    await startSurvey(tester);
    for (var i = 0; i < surveyQuestions.length; i++) {
      await tapText(tester, surveyQuestions[i].options.first.label);
    }
    expect(findText('결과 보기'), findsOneWidget);
    await tapText(tester, '이전');
    expect(findText(surveyQuestions[surveyQuestions.length - 2].title),
        findsOneWidget);
  });

  testWidgets('다시 진단하기로 들어와도 왼쪽 위 X로 홈에 돌아간다', (tester) async {
    await startSurvey(tester);
    for (var i = 0; i < surveyQuestions.length; i++) {
      await tapText(tester, surveyQuestions[i].options.first.label);
    }
    await tapText(tester, '결과 보기');
    await settle(tester);
    await tapText(tester, '나에게 맞는 상품 보기');
    expect(find.byType(HomeShell), findsOneWidget);

    await tapText(tester, '내 정보');
    await tapText(tester, '다시 진단하기');
    expect(find.byType(SurveyScreen), findsOneWidget);

    // 몇 질문 들어간 뒤에도 X는 바로 나가기
    await tester.enterText(find.byType(TextFormField), '30');
    await tester.pump();
    await tapText(tester, '다음');
    await tester.tap(find.byTooltip('진단 그만두기'));
    await settle(tester);
    expect(find.byType(SurveyScreen), findsNothing);
    expect(find.byType(HomeShell), findsOneWidget);
  });

  testWidgets('처음 진단에서 X를 누르면 시작 화면으로 돌아간다', (tester) async {
    await startSurvey(tester);
    await tester.tap(find.byTooltip('진단 그만두기'));
    await settle(tester);
    expect(find.byType(SurveyScreen), findsNothing);
    expect(findText('시작하기'), findsOneWidget);
  });
}
