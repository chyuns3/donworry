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
/// 카드와 같은 숫자(이 사람 기준 세후 최고 금리)를 강조색 선으로,
/// 한국은행 ECOS 시중 평균 금리(같은 세금 기준)를 회색 점선으로 함께 그린다.
/// 금감원은 상품별 지난 금리를 주지 않아서, 상품 선은 데이터를 받은 날부터 쌓인다.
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
    double tax(double rate) => Recommender.afterTaxOf(rate, p, widget.profile);
    final mine = [for (final r in p.rateHistory) _Pt(r.day, tax(r.rate))];
    final market = [for (final r in p.market?.points ?? const <RatePoint>[]) _Pt(r.day, tax(r.rate))];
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
                    child: mine.length < 2 && market.length < 2
                        ? _NotEnough(points: p.rateHistory)
                        : _Chart(
                            mine: mine,
                            market: market,
                            marketLabel: p.market?.label ?? '',
                            marketSource: p.market?.source ?? '',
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

class _Pt {
  const _Pt(this.day, this.value);

  final DateTime day;
  final double value;
}

String _change(BuildContext context, double change) => change.abs() < 0.005
    ? '그대로예요'
    : change > 0
        ? say(context, '${pct(change)}%p 올랐어요', '${pct(change)}% 올랐어요')
        : say(context, '${pct(-change)}%p 내렸어요', '${pct(-change)}% 내렸어요');

class _NotEnough extends StatelessWidget {
  const _NotEnough({required this.points});

  final List<RatePoint> points;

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
    required this.mine,
    required this.market,
    required this.marketLabel,
    required this.marketSource,
    required this.isSample,
    required this.taxFree,
  });

  final List<_Pt> mine;
  final List<_Pt> market;
  final String marketLabel;
  final String marketSource;
  final bool isSample;
  final bool taxFree;

  String _ym(DateTime d) => '${d.year % 100}년 ${d.month}월';

  @override
  Widget build(BuildContext context) {
    final lines = <String>[];
    if (mine.length >= 2) {
      lines.add('${say(context, '이 상품: ', '이 상품은 ')}'
          '${_monthDay(mine.first.day)} ${pct(mine.first.value)}% → ${_monthDay(mine.last.day)} ${pct(mine.last.value)}%, '
          '${_change(context, mine.last.value - mine.first.value)}');
    } else if (mine.isNotEmpty) {
      lines.add('${say(context, '이 상품: ', '이 상품은 ')}'
          '${_monthDay(mine.last.day)} ${pct(mine.last.value)}% '
          '${say(context, '(이날부터 기록 중)', '(이날부터 적어 두는 중)')}');
    }
    if (market.length >= 2) {
      lines.add('${say(context, '시중 평균: ', '다른 곳 평균은 ')}'
          '${_ym(market.first.day)} ${pct(market.first.value)}% → ${_ym(market.last.day)} ${pct(market.last.value)}%, '
          '${_change(context, market.last.value - market.first.value)}');
    }
    if (mine.isNotEmpty && market.isNotEmpty) {
      final gap = mine.last.value - market.last.value;
      if (gap.abs() >= 0.005) {
        lines.add(gap > 0
            ? say(context, '지금 시중 평균보다 ${pct(gap)}%p 높아요', '지금 다른 곳 평균보다 ${pct(gap)}% 더 줘요')
            : say(context, '지금 시중 평균보다 ${pct(-gap)}%p 낮아요', '지금 다른 곳 평균보다 ${pct(-gap)}% 덜 줘요'));
      }
    }
    final summary = lines.join('\n');
    final all = [...mine, ...market];
    final lo = all.map((p) => p.value).reduce((a, b) => a < b ? a : b);
    final hi = all.map((p) => p.value).reduce((a, b) => a > b ? a : b);
    final start = all.map((p) => p.day).reduce((a, b) => a.isBefore(b) ? a : b);
    final end = all.map((p) => p.day).reduce((a, b) => a.isAfter(b) ? a : b);

    Widget legend(Color color, String text, {bool dashed = false}) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 16,
              height: 3,
              // 자식이 없는 ColoredBox는 크기가 0이라 SizedBox.expand를 넣는다
              child: dashed
                  ? Row(children: [
                      Expanded(child: ColoredBox(color: color, child: const SizedBox.expand())),
                      const SizedBox(width: 3),
                      Expanded(child: ColoredBox(color: color, child: const SizedBox.expand())),
                    ])
                  : ColoredBox(color: color, child: const SizedBox.expand()),
            ),
            const SizedBox(width: 6),
            Flexible(child: Text(text, style: AppText.caption)),
          ],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(keepWords(summary), style: AppText.body.copyWith(color: AppColors.text)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 14,
          runSpacing: 4,
          children: [
            if (mine.isNotEmpty) legend(AppColors.accent, say(context, '이 상품', '이 상품')),
            if (market.isNotEmpty)
              legend(AppColors.textMuted, keepWords(marketLabel), dashed: true),
          ],
        ),
        const SizedBox(height: 12),
        Semantics(
          label: '금리 그래프. $summary',
          excludeSemantics: true,
          child: SizedBox(
            height: 150,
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
                      painter: _LinePainter(
                        mine: mine,
                        market: market,
                        start: start,
                        end: end,
                        progress: t,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const SizedBox(width: 36),
            Text(_ym(start), style: AppText.caption),
            const Spacer(),
            Text(_ym(end), style: AppText.caption),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          [
            taxFree
                ? say(context, '비과세 기준이에요.', '세금 없이 받는 이자로 그렸어요.')
                : say(context, '모두 세후 금리예요.', '모두 세금 떼면 받는 이자로 그렸어요.'),
            if (market.isNotEmpty && marketSource.isNotEmpty)
              say(context, '시중 평균: $marketSource.', '평균은 $marketSource 자료예요.'),
            if (isSample) say(context, '예시 기록이에요.', '연습용으로 지어낸 기록이에요.'),
          ].join(' '),
          style: AppText.caption,
        ),
      ],
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.mine,
    required this.market,
    required this.start,
    required this.end,
    required this.progress,
  });

  final List<_Pt> mine;
  final List<_Pt> market;
  final DateTime start;
  final DateTime end;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final all = [...mine, ...market].map((p) => p.value);
    final lo = all.reduce((a, b) => a < b ? a : b);
    final hi = all.reduce((a, b) => a > b ? a : b);
    // 변화가 작아도 납작하지 않게, 너무 커 보이지도 않게 위아래 여유
    final span = (hi - lo).clamp(0.2, double.infinity);
    final mid = (hi + lo) / 2;
    final top = mid + span / 2;
    final bottom = mid - span / 2;
    const pad = 8.0;
    final total = end.difference(start).inHours.clamp(1, 1 << 30);
    Offset at(_Pt p) => Offset(
          size.width * p.day.difference(start).inHours / total,
          pad + (size.height - pad * 2) * (top - p.value) / (top - bottom),
        );

    final grid = Paint()
      ..color = AppColors.fill
      ..strokeWidth = 1;
    for (final y in [pad, size.height / 2, size.height - pad]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    canvas.save();
    // 왼쪽부터 그려 나간다
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress + 8, size.height));

    // 시중 평균: 회색 점선
    if (market.length >= 2) {
      final paint = Paint()
        ..color = AppColors.textMuted
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;
      for (var i = 1; i < market.length; i++) {
        final a = at(market[i - 1]);
        final b = at(market[i]);
        final len = (b - a).distance;
        for (var d = 0.0; d < len; d += 8) {
          final t1 = d / len;
          final t2 = ((d + 4) / len).clamp(0.0, 1.0);
          canvas.drawLine(Offset.lerp(a, b, t1)!, Offset.lerp(a, b, t2)!, paint);
        }
      }
    }

    // 이 상품: 강조색 선과 점
    if (mine.length >= 2) {
      final line = Path()..moveTo(at(mine.first).dx, at(mine.first).dy);
      for (final p in mine.skip(1)) {
        line.lineTo(at(p).dx, at(p).dy);
      }
      canvas.drawPath(
        line,
        Paint()
          ..color = AppColors.accent
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }
    for (var i = 0; i < mine.length; i++) {
      final last = i == mine.length - 1;
      canvas.drawCircle(at(mine[i]), last ? 5 : 3, Paint()..color = AppColors.accent);
      if (last) canvas.drawCircle(at(mine[i]), 2.5, Paint()..color = Colors.white);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.progress != progress || old.mine != mine || old.market != market;
}
