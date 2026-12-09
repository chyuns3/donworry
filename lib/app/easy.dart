import 'package:flutter/widgets.dart';

/// 쉬운 말로 보기가 켜져 있는지 화면 어디서나 알 수 있게 한다.
/// MaterialApp.builder에서 ProfileProvider.easyMode로 감싼다.
/// 감싸지 않은 곳(위젯 테스트 등)에서는 꺼진 것으로 본다.
class EasyMode extends InheritedWidget {
  const EasyMode({super.key, required this.enabled, required super.child});

  final bool enabled;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EasyMode>()?.enabled ?? false;

  @override
  bool updateShouldNotify(EasyMode oldWidget) => enabled != oldWidget.enabled;
}

/// 보통 말과 쉬운 말 중 지금 켜진 쪽을 고른다.
/// 쓰는 곳: Text(say(context, '세후 연 3%', '세금 떼고 1년에 3%'))
String say(BuildContext context, String normal, String easy) =>
    keepWords(EasyMode.of(context) ? easy : normal);

/// 한글은 기본으로 글자 단위로 줄이 바뀌어 "기/다릴"처럼 낱말이 끊긴다.
/// 낱말 안의 글자 사이에 줄바꿈 금지 문자(U+2060)를 넣어 띄어쓰기에서만 줄이 바뀌게 한다.
/// 복사되는 글(가족에게 보내기)에는 쓰지 않는다.
String keepWords(String text) {
  final buffer = StringBuffer();
  final chars = text.runes.toList();
  for (var i = 0; i < chars.length; i++) {
    buffer.writeCharCode(chars[i]);
    if (i + 1 < chars.length && _joinable(chars[i]) && _joinable(chars[i + 1])) {
      buffer.writeCharCode(_wordJoiner);
    }
  }
  return buffer.toString();
}

const _wordJoiner = 0x2060;

bool _joinable(int c) => c != 0x20 && c != 0x0A && c != _wordJoiner;
