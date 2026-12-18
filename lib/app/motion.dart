import 'package:flutter/material.dart';

/// 움직임 규칙: 곡선 하나, 길이 세 가지.
/// 휴대폰의 '동작 줄이기'가 켜져 있으면 모든 움직임을 0으로 만든다.
///
/// 플랫폼마다 들어오는 신호가 다르다 (12주 암묵적 애니메이션 과제에서 엔진 소스로 확인):
///  * Android '애니메이션 삭제' → MediaQuery.disableAnimations
///  * iOS '동작 줄이기' → accessibilityFeatures.reduceMotion 만 (disableAnimations는 false 그대로)
///  * 웹 prefers-reduced-motion → 둘 다
/// 그래서 둘 중 하나라도 켜져 있으면 줄인다.
class Motion {
  Motion._();

  static const fast = Duration(milliseconds: 160);
  static const base = Duration(milliseconds: 260);
  static const slow = Duration(milliseconds: 420);
  static const curve = Curves.easeOutCubic;

  static bool reduced(BuildContext context) {
    final disable = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final iosReduce = View.maybeOf(context)
            ?.platformDispatcher
            .accessibilityFeatures
            .reduceMotion ??
        false;
    return disable || iosReduce;
  }

  static Duration of(BuildContext context, Duration duration) =>
      reduced(context) ? Duration.zero : duration;
}

/// 화면 전환: 살짝 위로 떠오르며 나타난다. Hero와 함께 쓸 수 있다.
Route<T> fadeRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: Motion.slow,
    reverseTransitionDuration: Motion.base,
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (context, animation, _, child) {
      if (Motion.reduced(context)) return child;
      final curved = CurvedAnimation(parent: animation, curve: Motion.curve);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.03), end: Offset.zero)
              .animate(curved),
          child: child,
        ),
      );
    },
  );
}
