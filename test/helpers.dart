import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 화면 글에는 한글 낱말이 끊기지 않게 줄바꿈 금지 문자(U+2060)가 들어 있다.
/// 그 문자를 빼고 비교해 글을 찾는다.
String plain(String? s) =>
    (s ?? '').replaceAll(String.fromCharCode(0x2060), '');

Finder findText(String text) => find.byWidgetPredicate(
      (w) => w is Text && plain(w.data ?? w.textSpan?.toPlainText()) == text,
      description: 'text "$text"',
    );

Finder findTextContaining(String part) => find.byWidgetPredicate(
      (w) => w is Text && plain(w.data ?? w.textSpan?.toPlainText()).contains(part),
      description: 'text containing "$part"',
    );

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
