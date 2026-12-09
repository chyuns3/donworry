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
    EasyMode.of(context) ? easy : normal;
