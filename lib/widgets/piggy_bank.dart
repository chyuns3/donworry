import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../app/motion.dart';

/// 돈 모으는 단계만큼 원화 동전이 쌓이는 돼지 저금통.
///
/// 왜 움직이나: 동전 하나가 저금통 입구로 쏙 들어가고 저금통이 살짝 출렁인 뒤
/// 안의 동전이 보이며 "지금 단계까지 모았다"를 글보다 먼저 알려 준다.
/// '동작 줄이기'가 켜져 있으면 동전은 떨어지지 않고 다 쌓인 모습만 바로 보여 준다.
///
/// 단계마다 (step):
///  0 비상금 마련: 안은 아직 비어 있다 (동전 하나가 막 들어가는 중)
///  1 목돈 모으기: 동전 몇 개가 바닥에 따로따로, 비쳐 보이게
///  2 조금 더 불리기: 안에 바닥부터 동전이 쌓이고(얼굴 쪽은 비움), 둘레에도 떨어져 있다
///
/// 그림 (assets/illust, 같은 200×170 칸): piggy_back(다리·꼬리·몸 바탕)
/// → 몸 모양으로 자른 동전들 + 분홍 막(유리처럼 비쳐 보이게) → piggy_front(테두리·얼굴).
class PiggyBank extends StatelessWidget {
  const PiggyBank({super.key, required this.step, this.width = 132});

  final int step;
  final double width;

  static const _w = 200.0;
  static const _h = 170.0;

  /// 저금통 입구(동전 구멍)의 가운데
  static const slot = Offset(100, 47);

  static const duration = Duration(milliseconds: 1500);

  /// 단계별로 안에 보이는 동전 (가운데 x, y, 지름, 기울기°, 눕힘 0~1)
  static const inside = <List<_Coin>>[
    [],
    [
      _Coin(66, 130, 26, -18, 0.9),
      _Coin(92, 135, 26, 12, 0.45),
      _Coin(118, 131, 26, 28, 0.8),
      _Coin(142, 126, 24, -8, 0.5),
      _Coin(104, 118, 24, -30, 0.95),
    ],
    [
      _Coin(59, 137, 26, 42, 0.95),
      _Coin(81, 139, 26, -15, 0.95),
      _Coin(102, 135, 24, -28, 0.85),
      _Coin(125, 137, 26, -40, 0.95),
      _Coin(142, 134, 24, -40, 0.95),
      _Coin(50, 118, 28, -5, 0.55),
      _Coin(72, 124, 26, 18, 0.85),
      _Coin(93, 118, 24, -5, 0.7),
      _Coin(115, 122, 24, 42, 0.7),
      _Coin(55, 106, 26, 8, 0.7),
      _Coin(80, 108, 24, -40, 0.45),
      _Coin(100, 105, 24, 30, 0.45),
      _Coin(119, 103, 24, -40, 0.45),
      _Coin(67, 89, 24, 42, 0.85),
      _Coin(90, 86, 26, -5, 0.7),
      _Coin(113, 92, 24, 18, 0.45),
      _Coin(82, 70, 24, -15, 0.55),
      _Coin(105, 75, 26, 42, 0.85),
    ],
  ];

  /// 가득 찼을 때 저금통 둘레 바닥에 떨어진 동전
  static const around = <_Coin>[
    _Coin(14, 158, 26, -10, 0.45),
    _Coin(38, 165, 24, 20, 0.5),
    _Coin(100, 165, 24, 0, 0.45),
    _Coin(170, 161, 26, 15, 0.5),
    _Coin(191, 152, 24, -18, 1),
  ];

  @override
  Widget build(BuildContext context) {
    final s = width / _w;
    final coins = inside[step.clamp(0, inside.length - 1)];
    final full = step >= inside.length - 1;
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: _h * s,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Motion.of(context, duration),
          builder: (context, t, _) {
            // 0~0.45 동전이 입구로 / 0.42~0.6 저금통이 살짝 출렁 / 0.45~1 안의 동전이 하나씩 보임
            final fall = _part(t, 0, 0.45);
            final wobble = math.sin(_part(t, 0.42, 0.6) * math.pi);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                if (full)
                  for (var i = 0; i < around.length; i++)
                    around[i].build(s, _part(t, 0.55 + i * 0.06, 0.8 + i * 0.04), drop: 10),
                Positioned.fill(
                  child: Transform.scale(
                    scaleX: 1 + 0.03 * wobble,
                    scaleY: 1 - 0.04 * wobble,
                    alignment: Alignment.bottomCenter,
                    child: Stack(
                      children: [
                        Positioned.fill(child: _svg('piggy_back')),
                        Positioned.fill(
                          child: ClipPath(
                            clipper: const _BodyClipper(),
                            child: Stack(
                              children: [
                                for (var i = 0; i < coins.length; i++)
                                  coins[i].build(
                                    s,
                                    _part(t, 0.45 + i * 0.025, 0.6 + i * 0.025),
                                    drop: 6,
                                    opacity: 0.9,
                                  ),
                                // 분홍 막: 동전이 저금통 안에 비쳐 보이게
                                Positioned.fill(
                                  child: ColoredBox(
                                    color: const Color(0xFFF9C5CF).withValues(alpha: 0.28),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned.fill(child: _svg('piggy_front')),
                      ],
                    ),
                  ),
                ),
                // 입구로 들어가는 동전: 입구 아래로 내려간 만큼 잘려 안으로 사라진다
                if (fall > 0 && fall < 1)
                  Positioned(
                    left: 0,
                    top: -60 * s,
                    width: width,
                    height: (60 + slot.dy) * s,
                    child: ClipRect(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          _Coin(
                            slot.dx,
                            60 - 22 + Curves.easeIn.transform(fall) * (slot.dy + 13 + 22),
                            26,
                            (1 - fall) * 160,
                            1,
                          ).build(s, 1),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// t가 [from, to] 구간에서 0→1로 가는 값
  static double _part(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);

  static Widget _svg(String name) =>
      SvgPicture.asset('assets/illust/$name.svg', fit: BoxFit.contain);
}

/// 원화 동전 하나. [tilt]는 눕힌 정도 (1 앞면, 0에 가까울수록 옆으로 누움).
class _Coin {
  const _Coin(this.x, this.y, this.size, this.angle, this.tilt);

  final double x;
  final double y;
  final double size;
  final double angle;
  final double tilt;

  /// [shown] 0→1 동안 위에서 [drop]만큼 내려앉으며 나타난다.
  Widget build(double s, double shown, {double drop = 0, double opacity = 1}) {
    final d = size * s;
    return Positioned(
      left: x * s - d / 2,
      top: (y - drop * (1 - shown)) * s - d / 2,
      width: d,
      height: d,
      child: Opacity(
        opacity: opacity * shown,
        child: Transform.rotate(
          angle: angle * math.pi / 180,
          child: Transform.scale(
            scaleY: tilt,
            child: SvgPicture.asset('assets/illust/coin.svg'),
          ),
        ),
      ),
    );
  }
}

/// 저금통 몸 모양 (piggy_back.svg의 몸과 같은 선)
class _BodyClipper extends CustomClipper<Path> {
  const _BodyClipper();

  @override
  Path getClip(Size size) {
    final k = size.width / PiggyBank._w;
    return Path()
      ..moveTo(36 * k, 94 * k)
      ..cubicTo(34 * k, 60 * k, 64 * k, 40 * k, 104 * k, 41 * k)
      ..cubicTo(146 * k, 42 * k, 171 * k, 63 * k, 171 * k, 95 * k)
      ..cubicTo(171 * k, 127 * k, 143 * k, 146 * k, 101 * k, 145 * k)
      ..cubicTo(62 * k, 144 * k, 38 * k, 125 * k, 36 * k, 94 * k)
      ..close();
  }

  @override
  bool shouldReclip(_BodyClipper old) => false;
}
