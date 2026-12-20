import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../app/motion.dart';

/// 돈 모으는 단계만큼 동전이 차오르는 돼지 저금통.
///
/// 왜 움직이나: 동전 하나가 저금통에 들어가고 그만큼 차오르는 모습으로
/// "지금 단계까지 모았다"는 것을 글보다 먼저 알려 준다.
/// '동작 줄이기'가 켜져 있으면 동전은 떨어지지 않고 찬 모습만 바로 보여 준다.
///
/// 그림은 세 겹이다 (assets/illust, 같은 200×170 칸):
///  piggy_back(다리·꼬리·몸 바탕) → piggy_coins(몸 모양 안의 동전, 아래부터 잘라 보임)
///  → piggy_front(테두리·귀·코·얼굴). 맨 위에 떨어지는 coin.
class PiggyBank extends StatelessWidget {
  const PiggyBank({super.key, required this.level, this.width = 128});

  /// 0(빈 저금통) ~ 1(가득)
  final double level;
  final double width;

  static const _w = 200.0;
  static const _h = 170.0;

  /// 그림 안에서 몸의 위·아래 (viewBox 기준)
  static const _bodyTop = 41.0;
  static const _bodyBottom = 145.0;

  static const _drop = Duration(milliseconds: 1100);

  @override
  Widget build(BuildContext context) {
    final height = width * _h / _w;
    final scale = width / _w;
    final coin = 30 * scale;
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Motion.of(context, _drop),
          builder: (context, t, _) {
            // 앞 40%: 동전이 떨어져 구멍으로 들어감 / 나머지: 동전이 차오름
            final fall = (t / 0.4).clamp(0.0, 1.0);
            final rise = Curves.easeOutCubic.transform(((t - 0.3) / 0.7).clamp(0.0, 1.0));
            final fill = level.clamp(0.0, 1.0) * rise;
            final dropping = t < 0.4;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(child: _svg('piggy_back')),
                Positioned.fill(
                  child: ClipRect(
                    clipper: _FillClipper(
                      top: (_bodyBottom - (_bodyBottom - _bodyTop) * fill) / _h,
                    ),
                    child: _svg('piggy_coins'),
                  ),
                ),
                Positioned.fill(child: _svg('piggy_front')),
                if (dropping)
                  Positioned(
                    left: 100 * scale - coin / 2,
                    top: (-28 + 62 * Curves.easeIn.transform(fall)) * scale - coin / 2,
                    width: coin,
                    height: coin,
                    child: Opacity(
                      opacity: fall < 0.8 ? 1 : (1 - fall) / 0.2,
                      child: _svg('coin'),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  static Widget _svg(String name) =>
      SvgPicture.asset('assets/illust/$name.svg', fit: BoxFit.contain);
}

/// 위쪽 [top] 비율 아래만 보이게 자른다.
class _FillClipper extends CustomClipper<Rect> {
  const _FillClipper({required this.top});

  final double top;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, size.height * top, size.width, size.height);

  @override
  bool shouldReclip(_FillClipper old) => old.top != top;
}
