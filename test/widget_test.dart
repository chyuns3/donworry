import 'package:donworry/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('시작하기를 누르면 나이 질문이 나온다', (tester) async {
    await tester.pumpWidget(const DonWorryApp());
    await tester.pumpAndSettle();

    expect(find.text('시작하기'), findsOneWidget);
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();

    expect(find.text('나이를 알려 주세요'), findsOneWidget);
  });

  testWidgets('나이가 19세 미만이면 쉬운 말로 알려 준다', (tester) async {
    await tester.pumpWidget(const DonWorryApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '15');
    await tester.pump();
    await tester.tap(find.text('다음'));
    await tester.pumpAndSettle();

    expect(find.text('만 19세부터 이용할 수 있어요'), findsOneWidget);
  });
}
