import 'package:flutter/material.dart';

import '../app/easy.dart';
import '../app/format.dart';
import '../app/motion.dart';
import '../app/theme.dart';
import '../logic/recommender.dart';
import '../models/product.dart';
import '../models/profile.dart';
import 'common.dart';

String _monthDay(DateTime d) => '${d.month}월 ${d.day}일';

/// 상품 상세의 '금리 변화 보기'. 누르면 지금까지 기록한 금리를 선 그래프로 보여 준다.
/// 카드와 같은 숫자(이 사람 기준 세후 최고 금리)를 그린다.
/// 금감원은 지난 금리를 주지 않아서, 실제 자료는 데이터를 받은 날부터 쌓인다.
class RateHistoryCard extends StatefulWidget {
  const RateHistoryCard({
    super.key,
    required this.product,
    required this.profile,
    required this.isSample,
    this.initiallyOpen = false,
  });

  final Product product;
  final Profile? profile;

  /// 예시 데이터면 '예시 기록'이라고 알린다.
  final bool isSample;
  final bool initiallyOpen;

  @override
  State<RateHistoryCard> createState() => _RateHistoryCardState();
}

class _RateHistoryCardState extends State<RateHistoryCard> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final easy = EasyMode.of(context);
    final p = widget.product;
    final points = p.rateHistory;
    final values = [
      for (final r in points) Recommender.afterTaxOf(r.rate, p, widget.profile),
    ];
    final rise = Recommender.recentRise(p);

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            expanded: _open,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() => _open = !_open),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
                child: Row(
                  children: [
                    const Icon(Icons.show_chart, size: 20, color: AppColors.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        say(context, '금리 변화 보기', '이자가 어떻게 바뀌었는지 보기'),
                        style: AppText.heading,
                      ),
                    ),
                    if (rise > 0)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Text(
                          easy ? '올랐어요' : '+${pct(rise)}%p',
                          style: AppText.caption.copyWith(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: Motion.of(context, Motion.fast),
                      child: const Icon(Icons.expand_more, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: Motion.of(context, Motion.base),
            curve: Motion.curve,
            alignment: Alignment.topCenter,
            child: !_open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: points.length < 2
                        ? _NotEnough(points: points, easy: easy)
                        : _Chart(
                            points: points,
                            values: values,
                            rise: rise,
                            isSample: widget.isSample,
                            taxFree: Recommender.isTaxFree(p, widget.profile),
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _NotEnough extends StatelessWidget {
  const _NotEnough({required this.points, required this.easy});

  final List<RatePoint> points;
  final bool easy;

  @override
  Widget build(BuildContext context) {
    final since = points.isEmpty ? null : _monthDay(points.first.day);
    final text = since == null
        ? say(context, '아직 기록한 금리가 없어요.', '아직 적어 둔 이자가 없어요.')
        : say(
            context,
            '$since부터 금리를 기록하고 있어요. 금감원은 지난 금리를 알려 주지 않아서, 새로 받을 때마다 쌓여요.',
            '$since부터 이자를 적어 두고 있어요. 새로 받아 올 때마다 늘어나요.',
          );
    return Text(text, style: AppText.body);
  }
}

class _Chart extends StatelessWidget {
  const _Chart({
    required this.points,
    required this.values,
    required this.rise,
    required this.isSample,
    required this.taxFree,
  });

  final List<RatePoint> points;
  final List<double> values;
  final double rise;
  final bool isSample;
  final bool taxFree;

  @override
  Widget build(BuildContext context) {
    final first = values.first;
    final last = values.last;
    final from = _monthDay(points.first.day);
    final to = _monthDay(points.last.day);
    final change = last - first;
    final changeText = change.abs() < 0.005
        ? say(context, '그대로예요', '그대로예요')
        : change > 0
            ? say(context, '${pct(change)}%p 올랐어요', '${pct(change)}% 올랐어요')
            : say(context, '${pct(-change)}%p 내렸어요', '${pct(-change)}% 내렸어요');
    final summary = '$from 연 ${pct(first)}% → $to 연 ${pct(last)}%, $changeText';
    final lo = values.reduce((a, b) => a < b ? a : b);
    final hi = values.reduce((a, b) => a > b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(keepWords(summary), style: AppText.body.copyWith(color: AppColors.text)),
        const SizedBox(height: 16),
        Semantics(
          label: '금리 그래프. $summary',
          excludeSemantics: true,
          child: SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${pct(hi)}%', style: AppText.caption),
                    Text('${pct(lo)}%', style: AppText.caption),
                  ],
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: Motion.of(context, Motion.slow),
                    curve: Motion.curve,
                    builder: (context, t, _) => CustomPaint(
                      painter: _LinePainter(values: values, progress: t),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const SizedBox(width: 36),
            Text(from, style: AppText.caption),
            const Spacer(),
            Text(to, style: AppText.caption),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          [
            taxFree
                ? say(context, '비과세 최고 금리예요.', '세금 없이 받는 가장 높은 이자예요.')
                : say(context, '세후 최고 금리예요.', '세금 떼면 받는 가장 높은 이자예요.'),
            if (isSample) say(context, '예시 기록이에요.', '연습용으로 지어낸 기록이에요.'),
          ].join(' '),
          style: AppText.caption,
        ),
      ],
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({required this.values, required this.progress});

  final List<double> values;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final lo = values.reduce((a, b) => a < b ? a : b);
    final hi = values.reduce((a, b) => a > b ? a : b);
    // 변화가 작아도 납작하지 않게, 너무 커 보이지도 않게 위아래 여유
    final span = (hi - lo).clamp(0.2, double.infinity);
    final mid = (hi + lo) / 2;
    final top = mid + span / 2;
    final bottom = mid - span / 2;
    const pad = 8.0;
    Offset at(int i) => Offset(
          values.length == 1 ? size.width / 2 : size.width * i / (values.length - 1),
          pad + (size.height - pad * 2) * (top - values[i]) / (top - bottom),
        );

    final grid = Paint()
      ..color = AppColors.fill
      ..strokeWidth = 1;
    for (final y in [pad, size.height / 2, size.height - pad]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final line = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      line.lineTo(at(i).dx, at(i).dy);
    }
    // 왼쪽부터 그려 나간다
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress + 6, size.height));
    final area = Path.from(line)
      ..lineTo(at(values.length - 1).dx, size.height)
      ..lineTo(at(0).dx, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = AppColors.accent.withValues(alpha: 0.08));
    canvas.drawPath(
      line,
      Paint()
        ..color = AppColors.accent
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    for (var i = 0; i < values.length; i++) {
      final last = i == values.length - 1;
      canvas.drawCircle(at(i), last ? 5 : 3, Paint()..color = AppColors.accent);
      if (last) canvas.drawCircle(at(i), 2.5, Paint()..color = Colors.white);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.progress != progress || old.values != values;
}
