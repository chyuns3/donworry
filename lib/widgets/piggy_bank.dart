import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../app/motion.dart';

/// 돈 모으는 단계만큼 원화 동전이 쌓이고, 단계가 높을수록 조금씩 통통해지는 돼지 저금통.
///
/// 왜 움직이나:
///  * 동전 하나가 뒤집히며 저금통 입구로 쏙 들어가고, 저금통이 지난 단계 크기에서
///    지금 단계 크기로 부풀며 안의 동전이 보인다 → "지금 단계까지 모았다"를 글보다 먼저 알린다.
///  * 화면을 위아래로 움직이면 안의 동전이 관성으로 살짝 출렁였다 제자리로 돌아온다
///    → 저금통 안에 진짜 동전이 들어 있는 것처럼 느끼게 한다.
/// '동작 줄이기'가 켜져 있으면 둘 다 하지 않고 지금 단계 모습만 보여 준다.
///
/// 단계마다 (step):
///  0 비상금 마련: 안은 아직 비어 있다 (동전 하나가 막 들어가는 중)
///  1 목돈 모으기: 바닥에 동전 몇 개가 따로따로, 비쳐 보이게
///  2 조금 더 불리기: 바닥부터 동전이 쌓이고(얼굴 쪽은 비움), 둘레에도 떨어져 있다
///
/// 그림 (assets/illust): piggy_back(다리·꼬리·몸 바탕) → 몸 모양으로 자른 동전 + 분홍 막
/// → piggy_front(테두리·얼굴). 동전은 네 각도(앞면·비스듬·누움·옆면) SVG를 섞어 쓴다.
class PiggyBank extends StatefulWidget {
  const PiggyBank({super.key, required this.step, this.width = 140});

  final int step;

  /// 가장 큰(마지막 단계) 저금통의 너비. 단계가 낮으면 이 안에서 조금 작게 그린다.
  final double width;

  static const viewW = 200.0;
  static const viewH = 170.0;

  /// 저금통 입구(동전 구멍)의 가운데
  static const slot = Offset(100, 47);

  static const duration = Duration(milliseconds: 1700);

  /// 단계별 크기 (가로, 세로). 가로가 조금 더 커져 통통해진다.
  static Size scaleFor(int step) => Size(0.86 + 0.07 * step, 0.89 + 0.055 * step);

  /// 단계별 안의 동전. 바닥부터 빈틈없이 쌓아 둔다 (아래부터 그려야 위 동전이 앞에 얹힌다).
  ///  1단계는 비어 있고, 2단계는 바닥에 낮은 더미, 3단계는 가운데가 봉긋하게 거의 가득.
  static final inside = <List<PiggyCoin>>[
    const [],
    _heap(seed: 2, top: 122, mound: 12),
    _heap(seed: 5, top: 62, mound: 30),
  ];

  /// 몸(가운데 103,93 · 반지름 67×53) 안에 아래에서 [top]까지 동전 더미를 쌓는다.
  /// 가장자리는 [mound]만큼 낮아 가운데가 봉긋하다. 눈 둘레는 비운다.
  static List<PiggyCoin> _heap({required int seed, required double top, required double mound}) {
    final r = math.Random(seed);
    final coins = <PiggyCoin>[];
    var row = 0;
    for (var y = 146.0; y >= top - 4; y -= 7.5, row++) {
      final t = (y - 93) / 53;
      if (t.abs() >= 1) continue;
      final half = 67 * math.sqrt(1 - t * t) - 4;
      for (var x = 103 - half + (row.isOdd ? 7 : 0); x <= 103 + half; x += 14) {
        final cx = x + r.nextDouble() * 6 - 3;
        final cy = y + r.nextDouble() * 4 - 2;
        final edge = (cx - 103) / 67;
        if (cy < top + mound * edge * edge) continue;
        if ((Offset(cx, cy) - const Offset(141, 80)).distance < 15) continue;
        final pick = r.nextDouble();
        final low = y > 128;
        final view = pick < (low ? 0.5 : 0.3)
            ? CoinView.flat
            : pick < (low ? 0.9 : 0.7)
                ? CoinView.tilt
                : pick < (low ? 0.95 : 0.88)
                    ? CoinView.front
                    : CoinView.side;
        coins.add(PiggyCoin(cx, cy, 24 + r.nextDouble() * 5, r.nextDouble() * 70 - 35, view));
      }
    }
    return coins;
  }

  /// 가득 찼을 때 저금통 둘레 바닥에 떨어진 동전
  static const around = <PiggyCoin>[
    PiggyCoin(16, 160, 28, 0, CoinView.flat),
    PiggyCoin(40, 165, 22, -10, CoinView.flat),
    PiggyCoin(104, 166, 22, 6, CoinView.flat),
    PiggyCoin(176, 160, 26, 10, CoinView.tilt),
    PiggyCoin(193, 151, 24, -14, CoinView.front),
  ];

  @override
  State<PiggyBank> createState() => _PiggyBankState();
}

class _PiggyBankState extends State<PiggyBank> with SingleTickerProviderStateMixin {
  // 동전 출렁임: 용수철 하나 (d: 밀린 정도, v: 속도). 동전마다 무게를 달리 곱한다.
  late final Ticker _ticker = createTicker(_tick);
  double _d = 0;
  double _v = 0;
  Duration _last = Duration.zero;

  ScrollPosition? _position;
  double? _lastPixels;

  static const _stiffness = 170.0;
  static const _damping = 9.0;
  static const _maxShift = 7.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_onScroll);
      _position = position;
      _lastPixels = position?.hasPixels == true ? position!.pixels : null;
      _position?.addListener(_onScroll);
    }
  }

  void _onScroll() {
    final position = _position;
    if (position == null || !position.hasPixels) return;
    final pixels = position.pixels;
    final delta = pixels - (_lastPixels ?? pixels);
    _lastPixels = pixels;
    if (delta == 0 || !mounted || Motion.reduced(context)) return;
    // 화면이 위로 가면(delta > 0) 동전은 관성으로 아래로 밀린다
    _v = (_v + delta * 4).clamp(-260.0, 260.0);
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.032);
    _last = elapsed;
    final a = -_stiffness * _d - _damping * _v;
    _v += a * dt;
    _d = (_d + _v * dt).clamp(-_maxShift, _maxShift);
    if (_d.abs() < 0.02 && _v.abs() < 0.3) {
      _d = 0;
      _v = 0;
      _ticker.stop();
    }
    setState(() {});
  }

  @override
  void dispose() {
    _position?.removeListener(_onScroll);
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.step.clamp(0, PiggyBank.inside.length - 1);
    final coins = PiggyBank.inside[step];
    final full = step == PiggyBank.inside.length - 1;
    final from = step == 0
        ? Size(PiggyBank.scaleFor(0).width * 0.95, PiggyBank.scaleFor(0).height * 0.95)
        : PiggyBank.scaleFor(step - 1);
    final to = PiggyBank.scaleFor(step);
    final s = widget.width / PiggyBank.viewW;

    return ExcludeSemantics(
      child: SizedBox(
        width: widget.width,
        height: PiggyBank.viewH * s,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Motion.of(context, PiggyBank.duration),
          builder: (context, t, _) {
            // 0~0.42 동전이 입구로 / 0.4~0.9 저금통이 부풀어 지금 단계 크기로 / 0.45~1 안의 동전이 보임
            final fall = _part(t, 0, 0.42);
            final grow = Curves.easeOutBack.transform(_part(t, 0.4, 0.9));
            final sx = _lerp(from.width, to.width, grow);
            final sy = _lerp(from.height, to.height, grow);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: Transform(
                    alignment: const Alignment(0, 0.86), // 발 밑을 기준으로 커진다
                    transform: Matrix4.diagonal3Values(sx, sy, 1),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        if (full)
                          for (var i = 0; i < PiggyBank.around.length; i++)
                            PiggyBank.around[i].build(
                              s,
                              _part(t, 0.55 + i * 0.06, 0.8 + i * 0.04),
                              drop: 10,
                              shake: _d * 0.3 * _weight(i),
                            ),
                        Positioned.fill(child: _svg('piggy_back')),
                        Positioned.fill(
                          child: ClipPath(
                            clipper: const _BodyClipper(),
                            child: Stack(
                              children: [
                                for (var i = 0; i < coins.length; i++)
                                  coins[i].build(
                                    s,
                                    _part(t, 0.45 + 0.3 * i / coins.length,
                                        0.62 + 0.3 * i / coins.length),
                                    drop: 6,
                                    opacity: 0.92,
                                    // 위에 있는 동전일수록 더 출렁인다
                                    shake: _d * _weight(i) * (1 + (145 - coins[i].y) / 120),
                                    sway: i.isEven ? 1 : -1,
                                  ),
                                // 분홍 막: 동전이 저금통 안에 비쳐 보이게
                                Positioned.fill(
                                  child: ColoredBox(
                                    color: const Color(0xFFF9C5CF).withValues(alpha: 0.26),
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
                // 입구로 들어가는 동전: 뒤집히며 떨어지고, 입구 아래로 내려간 만큼 잘려 안으로 사라진다
                if (fall > 0 && fall < 1) _fallingCoin(s, fall, from),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _fallingCoin(double s, double fall, Size scale) {
    // 입구는 발 밑(0.86 지점)을 기준으로 줄어든 저금통 위에 있다
    final pivotY = PiggyBank.viewH * (1 + 0.86) / 2;
    final slotY = pivotY - (pivotY - PiggyBank.slot.dy) * scale.height;
    const lead = 60.0;
    const size = 26.0;
    final y = lead - 24 + Curves.easeIn.transform(fall) * (slotY + 14 + 24);
    final flip = math.cos(fall * math.pi * 3).abs().clamp(0.18, 1.0);
    return Positioned(
      left: 0,
      top: -lead * s,
      width: widget.width,
      height: (lead + slotY) * s,
      child: ClipRect(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: (PiggyBank.slot.dx - size / 2) * s,
              top: (y - size / 2) * s,
              width: size * s,
              height: size * s,
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.diagonal3Values(flip, 1, 1),
                child: _svg('coin_front'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 동전마다 다른 무게 (0.6~1.1)
  static double _weight(int i) => 0.6 + (i * 37 % 50) / 100;

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  /// t가 [from, to] 구간에서 0→1로 가는 값
  static double _part(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);
}

Widget _svg(String name) => SvgPicture.asset('assets/illust/$name.svg', fit: BoxFit.contain);

/// 동전을 보는 각도
enum CoinView {
  front('coin_front'),
  tilt('coin_tilt'),
  flat('coin_flat'),
  side('coin_side');

  const CoinView(this.asset);
  final String asset;
}

/// 원화 동전 하나 (가운데 x, y, 크기, 기울기°, 보는 각도). 좌표는 200×170 그림 기준.
class PiggyCoin {
  const PiggyCoin(this.x, this.y, this.size, this.angle, this.view);

  final double x;
  final double y;
  final double size;
  final double angle;
  final CoinView view;

  /// [shown] 0→1 동안 위에서 [drop]만큼 내려앉으며 나타난다.
  /// [shake]만큼 아래로 밀리고 [sway] 쪽으로 조금 기운다 (스크롤 관성).
  Widget build(
    double s,
    double shown, {
    double drop = 0,
    double opacity = 1,
    double shake = 0,
    double sway = 1,
  }) {
    final d = size * s;
    return Positioned(
      left: (x + shake * 0.35 * sway) * s - d / 2,
      top: (y - drop * (1 - shown) + shake) * s - d / 2,
      width: d,
      height: d,
      child: Opacity(
        opacity: opacity * shown,
        child: Transform.rotate(
          angle: (angle + shake * 2.5 * sway) * math.pi / 180,
          child: _svg(view.asset),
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
    final k = size.width / PiggyBank.viewW;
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
