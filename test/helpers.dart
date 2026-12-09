import 'package:flutter/widgets.dart';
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
