import 'package:donworry/logic/glossary.dart';
import 'package:donworry/screens/glossary_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('풀이하는 말은 겹치지 않고 모두 예가 있다', () {
    expect(glossary.map((t) => t.word).toSet().length, glossary.length);
    expect(glossary.every((t) => t.example.isNotEmpty), isTrue);
  });

  testWidgets('찾기 칸에 적으면 그 말만 남고, 누르면 풀이가 펼쳐진다', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: GlossaryScreen()));
    await tester.enterText(find.byType(TextField), '비과세');
    await tester.pumpAndSettle();
    expect(find.text('비과세'), findsWidgets);
    expect(find.text('ETF'), findsNothing);

    await tester.tap(find.text('비과세').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('만 65세 이상은'), findsOneWidget);
  });
}
