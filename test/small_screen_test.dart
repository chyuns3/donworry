import 'package:donworry/data/product_repository.dart';
import 'package:donworry/logic/survey.dart';
import 'package:donworry/main.dart';
import 'package:donworry/screens/home_shell.dart';
import 'package:donworry/screens/product_detail_screen.dart';
import 'package:donworry/widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// 작은 휴대폰(360×740)에서 쉬운 말 + 큰 글씨(1.25배)로 모든 화면을 지나간다.
/// 글자가 넘치면(RenderFlex overflow) 테스트가 실패한다.
Future<void> settle(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  // 목록 아래쪽에 있어 아직 안 그려졌으면 조금씩 내려 본다.
  for (var i = 0; i < 6 && findText(text).evaluate().isEmpty; i++) {
    final lists = find.byType(Scrollable).hitTestable();
    if (lists.evaluate().isEmpty) break;
    await tester.drag(lists.first, const Offset(0, -250));
    await tester.pumpAndSettle();
  }
  if (findText(text).evaluate().isEmpty) {
    final shown = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).toList();
    fail('"$text" 없음. 보이는 글: $shown');
  }
  // 탭이 겹쳐 있어 같은 글이 숨은 탭에도 있으면, 앞쪽(지금 탭) 것을 누른다.
  final finder = findText(text).first;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await settle(tester);
}

Future<void> walk(WidgetTester tester, {required int age, required bool easy}) async {
  tester.view.physicalSize = const Size(360 * 3, 740 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    DonWorryApp(repository: MockProductRepository(delay: Duration.zero)),
  );
  await settle(tester);

  if (easy) {
    await tester.ensureVisible(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await settle(tester);
  }

  await tapText(tester, '시작하기');
  await tester.enterText(find.byType(TextFormField), '$age');
  await tester.pump();
  await tapText(tester, '다음');
  expect(findText(surveyQuestions.first.titleText(easy)), findsOneWidget,
      reason: '나이 다음에 첫 질문이 나와야 한다');

  for (var i = 0; i < surveyQuestions.length; i++) {
    // 가장 큰 점수(마지막 선택지)를 골라 투자 상품까지 보이게 한다.
    // 고르면 자동으로 다음 질문으로 넘어간다. 마지막만 '결과 보기'를 누른다.
    await tapText(tester, surveyQuestions[i].options.last.text(easy));
  }
  await tapText(tester, '결과 보기');

  await settle(tester);
  await tapText(tester, '나에게 맞는 상품 보기');
  expect(find.byType(HomeShell), findsOneWidget);

  // 추천 목록 → 첫 상품 상세 → 돌아오기
  await tester.ensureVisible(find.byType(ProductCard).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byType(ProductCard).first);
  await settle(tester);
  expect(find.byType(ProductDetailScreen), findsOneWidget);
  await tester.pageBack();
  await settle(tester);

  // 도구 탭의 모든 도구 열고 닫기
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: findText('도구')));
  await settle(tester);
  for (final title in [
    easy ? '목표만큼 모으기' : '목표 금액 모으기',
    '사기인지 확인하기',
    '가족에게 보내기',
    '어려운 말 풀이',
  ]) {
    await tapText(tester, title);
    await tester.pageBack();
    await settle(tester);
  }

  // 내 정보
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: findText('내 정보')));
  await settle(tester);
}

void main() {
  testWidgets('작은 화면 + 쉬운 말·큰 글씨 (65세): 넘치는 글자가 없다', (tester) async {
    await walk(tester, age: 70, easy: true);
  });

  testWidgets('작은 화면 + 보통 글씨 (25세): 넘치는 글자가 없다', (tester) async {
    await walk(tester, age: 25, easy: false);
  });
}
