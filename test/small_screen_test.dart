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

  // 분류 버튼: 전체보기를 켰다 끈다 (작은 화면에서 버튼이 넘치지 않는지)
  await tapText(tester, easy ? '모두 보기' : '전체보기');
  await tapText(tester, easy ? '모두 보기' : '전체보기');

  // 추천 목록 → 첫 상품 상세 → 돌아오기
  await tester.scrollUntilVisible(
    find.byType(ProductCard).first,
    250,
    scrollable: find.byType(Scrollable).hitTestable().first,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byType(ProductCard).first);
  await settle(tester);
  expect(find.byType(ProductDetailScreen), findsOneWidget);
  await tester.pageBack();
  await settle(tester);

  // 검색: 최근 검색어 화면 → '적금' 검색 결과 → 돌아오기
  await tester.scrollUntilVisible(
    find.byTooltip('상품 검색'),
    -250,
    scrollable: find.byType(Scrollable).hitTestable().first,
  );
  await tester.tap(find.byTooltip('상품 검색'));
  await settle(tester);
  await tester.enterText(find.byType(TextField), '적금');
  await settle(tester);
  expect(findTextContaining('개 찾았어요'), findsOneWidget);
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
