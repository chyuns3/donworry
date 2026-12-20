import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/easy.dart';
import '../app/format.dart';
import '../app/motion.dart';
import '../app/theme.dart';
import '../models/market_stats.dart';
import '../viewmodels/product_provider.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';

/// 10개 중 몇 개 (0.33 → 3)
int outOfTen(double share) => (share * 10).round();

/// 돈워리 추천 목록과 전체를 견준 한 문장.
/// 추천 목록은 최대 금리 순으로 골라서, 기본 금리는 전체보다 낮을 수 있다.
String pickedInsight(MarketStats s, {bool easy = false}) {
  final pb = s.picked.baseAvg, ab = s.all.baseAvg;
  if (pb == null || ab == null) return '';
  if (pb < ab) {
    return easy
        ? '추천 목록은 조건을 다 채우면 이자가 많지만, 조건 없이 받는 이자는 전체 평균보다 적어요. 조건을 채울 수 있는지 꼭 보세요'
        : '추천 목록은 최대 금리가 높은 대신, 우대 조건 없이 받는 기본 금리는 전체 평균보다 낮아요. 조건을 채울 수 있는지 꼭 확인하세요';
  }
  return easy ? '추천 목록은 조건 없이 받는 이자도 전체 평균보다 많아요' : '추천 목록은 기본 금리도 전체 평균보다 높아요';
}

String _md(DateTime d) => '${d.month}월 ${d.day}일';

/// 금리 변화 한 문장: 오른 상품과 내린 상품 중 어느 쪽이 많은지
String changeSummary(RateChanges c, {bool easy = false}) {
  final since = '${_md(c.from)} 이후';
  if (c.up == 0 && c.down == 0) {
    return easy ? '$since 이자가 바뀐 상품이 없어요' : '$since 금리가 바뀐 상품이 없어요';
  }
  if (c.down > c.up) {
    return easy
        ? '$since 이자를 올린 곳보다 내린 곳이 많아요'
        : '$since 금리를 올린 상품보다 내린 상품이 많아요';
  }
  if (c.up > c.down) {
    return easy
        ? '$since 이자를 내린 곳보다 올린 곳이 많아요'
        : '$since 금리를 내린 상품보다 올린 상품이 많아요';
  }
  return easy ? '$since 올린 곳과 내린 곳이 같아요' : '$since 오른 상품과 내린 상품 수가 같아요';
}

/// 도구 탭의 '숫자로 보는 예금·적금'.
/// 금감원에 올라온 12개월 예금·적금 전부를 돈워리가 세어 본 통계를 보여 준다 (계산은 tools/finlife/stats.mjs).
/// Stateless: 통계는 ProductProvider가 받아 두고, 이 화면은 그리기만 해서
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          say(context, '숫자로 보는 예금·적금', '예금·적금, 숫자로 보기'),
          style: AppText.label,
        ),
      ),
      body: FutureBuilder<MarketStats?>(
        future: products.stats,
        builder: (context, snap) {
          final Widget child;
          if (snap.connectionState != ConnectionState.done) {
            child = const Center(
              key: ValueKey('loading'),
              child: CircularProgressIndicator(),
            );
          } else if (snap.hasError) {
            child = _Message(
              key: const ValueKey('error'),
              icon: Icons.wifi_off_rounded,
              title: '통계를 불러오지 못했어요',
              message: '상품 서버에 연결하지 못했어요. 연결을 확인하고 다시 시도해 주세요',
              actionLabel: '다시 불러오기',
              onAction: products.reloadStats,
            );
          } else if (snap.data == null || snap.data!.n == 0) {
            child = _Message(
              key: const ValueKey('empty'),
              icon: Icons.bar_chart_rounded,
              title: '아직 통계가 없어요',
              message: products.usingSample
                  ? '예시 데이터는 상품이 몇 개뿐이라 통계를 내지 않아요'
                  : '금감원 자료를 받으면 돈워리가 통계를 만들어요',
            );
          } else {
            child = _StatsView(key: const ValueKey('data'), stats: snap.data!);
          }
          return AnimatedSwitcher(
            duration: Motion.of(context, Motion.base),
            child: child,
          );
        },
      ),
    );
  }
}

class _StatsView extends StatelessWidget {
  const _StatsView({super.key, required this.stats});

  final MarketStats stats;

  @override
  Widget build(BuildContext context) {
    final s = stats;
    final easy = EasyMode.of(context);
    final groups = s.groups.where((g) => g.n > 0 && g.maxAvg != null).toList();
    final scale = groups
        .map((g) => g.maxAvg!)
        .fold<double>(0, (a, b) => b > a ? b : a);
    final month = s.versusMarket.isEmpty
        ? ''
        : _month(s.versusMarket.first.marketMonth);

    final cards = <Widget>[
      // 1. 기본·최대 금리
      _Section(
        title: say(context, '평균 금리', '평균 이자'),
        caption: say(
          context,
          '진한 부분은 조건 없이 받는 기본 금리, 연한 부분은 우대 조건을 채워야 더 받는 금리예요',
          '진한 부분은 그냥 받는 이자, 연한 부분은 조건을 채워야 더 받는 이자예요',
        ),
        children: [
          for (final g in groups) _RateBar(group: g, scale: scale, easy: easy),
          const SizedBox(height: 2),
          _Legend(easy: easy),
        ],
      ),
      // 2. 금리 변화 (돈워리가 쌓은 기록)
      if (s.changes case final c?)
        _Section(
          title: say(context, '금리가 바뀐 상품', '이자가 바뀐 상품'),
          caption: say(
            context,
            '금감원은 지난 금리를 주지 않아서, 돈워리가 자료를 받을 때마다 쌓은 기록(${c.days}번)으로 셌어요. 우대 조건을 채운 최고 금리 기준이에요',
            '돈워리가 자료를 받을 때마다 적어 둔 기록(${c.days}번)으로 셌어요',
          ),
          children: [_ChangesView(changes: c, easy: easy)],
        ),
      // 3. 시중 평균과 견주기
      if (s.versusMarket.isNotEmpty)
        _Section(
          title: say(context, '시중 평균보다 높은 상품', '보통보다 이자를 더 주는 곳'),
          caption: say(
            context,
            '한국은행 $month 평균 금리와 기본 금리를 견줬어요',
            '한국은행이 낸 $month 평균과, 조건 없이 받는 이자를 견줬어요',
          ),
          children: [
            for (final v in s.versusMarket) _ShareRow(v: v, easy: easy),
          ],
        ),
      // 4. 추천 목록 vs 전체
      _Section(
        title: say(context, '돈워리 추천 목록과 전체', '추천 목록은 어떤가요'),
        children: [
          const _CompareHeader(),
          _CompareLine(
            label: say(context, '최대 금리 평균', '조건 다 채우면'),
            picked: s.picked.maxAvg,
            all: s.all.maxAvg,
          ),
          _CompareLine(
            label: say(context, '기본 금리 평균', '조건 없이'),
            picked: s.picked.baseAvg,
            all: s.all.baseAvg,
          ),
          const SizedBox(height: 10),
          Text(
            keepWords(pickedInsight(s, easy: easy)),
            style: AppText.body.copyWith(fontSize: 15),
          ),
        ],
      ),
      // 5. 가입 조건
      _Section(
        title: say(context, '가입 조건이 있는 상품', '아무나 못 드는 상품'),
        children: [
          Text(
            keepWords(
              say(
                context,
                '${s.n}개 중 ${s.ageLimited}개는 나이 조건이, ${s.firstCustomerOnly}개는 첫 거래 고객만 들 수 있어요',
                '${s.n}개 중 ${s.ageLimited}개는 나이가 맞아야, ${s.firstCustomerOnly}개는 그 은행이 처음인 사람만 들 수 있어요',
              ),
            ),
            style: AppText.body.copyWith(fontSize: 15),
          ),
        ],
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(
          keepWords(
            say(
              context,
              '12개월 예금·적금 ${s.n}개를\n돈워리가 직접 세어 봤어요',
              '1년짜리 예금·적금 ${s.n}개를\n돈워리가 직접 세어 봤어요',
            ),
          ),
          style: AppText.heading,
        ),
        const SizedBox(height: 4),
        Text('${dotDate(s.asOf)} 기준', style: AppText.caption),
        const SizedBox(height: 20),
        for (var i = 0; i < cards.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: FadeSlideIn(
              delay: Duration(milliseconds: 50 * i),
              child: cards[i],
            ),
          ),
        const SizedBox(height: 4),
        Text(
          keepWords(
            [
              '자료: 금융감독원 금융상품한눈에 (${dotDate(s.asOf)}), 돈워리가 직접 계산',
              if (s.marketSource.isNotEmpty) '시중 평균: ${s.marketSource}',
              if (s.excludedForKids > 0) '어린이 전용 상품 ${s.excludedForKids}개는 뺐어요',
              '정부 공식 통계가 아니에요. 금리는 세전이에요',
            ].join('\n'),
          ),
          style: AppText.caption,
        ),
      ],
    );
  }
}

String _month(String ym) {
  final parts = ym.split('-');
  return parts.length == 2
      ? '${parts[0]}년 ${int.tryParse(parts[1]) ?? parts[1]}월'
      : ym;
}

class _ChangesView extends StatelessWidget {
  const _ChangesView({required this.changes, required this.easy});

  final RateChanges changes;
  final bool easy;

  @override
  Widget build(BuildContext context) {
    final c = changes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _MoveCount(
                icon: Icons.arrow_upward_rounded,
                color: AppColors.accent,
                label: easy ? '올린 곳' : '오른 상품',
                count: c.up,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MoveCount(
                icon: Icons.arrow_downward_rounded,
                color: AppColors.textSub,
                label: easy ? '내린 곳' : '내린 상품',
                count: c.down,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          keepWords(changeSummary(c, easy: easy)),
          style: AppText.body.copyWith(fontSize: 15),
        ),
        if (c.lastFrom case final last? when last.isAfter(c.from))
          Text(
            keepWords(
              '지난번(${_md(last)}) 받은 뒤로는 ${c.lastUp}개 오르고 ${c.lastDown}개 내렸어요',
            ),
            style: AppText.caption,
          ),
        if (c.topUp.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(easy ? '많이 올린 곳' : '많이 오른 상품', style: AppText.caption),
          const SizedBox(height: 4),
          for (final m in c.topUp) _MoveRow(move: m),
        ],
        if (c.topDown.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(easy ? '많이 내린 곳' : '많이 내린 상품', style: AppText.caption),
          const SizedBox(height: 4),
          for (final m in c.topDown) _MoveRow(move: m),
        ],
      ],
    );
  }
}

class _MoveCount extends StatelessWidget {
  const _MoveCount({
    required this.icon,
    required this.color,
    required this.label,
    required this.count,
  });

  final IconData icon;
  final Color color;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label $count개',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 4),
                Flexible(child: Text(label, style: AppText.caption)),
              ],
            ),
            const SizedBox(height: 2),
            Text('$count개', style: AppText.figureSmall.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}

class _MoveRow extends StatelessWidget {
  const _MoveRow({required this.move});

  final RateMove move;

  @override
  Widget build(BuildContext context) {
    final change = '${pct(move.before)}% → ${pct(move.after)}%';
    return Semantics(
      label: '${move.provider} ${move.name}, $change',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${move.provider} · ${move.name}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.label.copyWith(fontSize: 14),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              change,
              style: AppText.caption.copyWith(
                color: move.diff > 0 ? AppColors.accent : AppColors.textSub,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, this.caption, required this.children});

  final String title;
  final String? caption;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppText.label.copyWith(fontWeight: FontWeight.w600),
          ),
          if (caption != null) ...[
            const SizedBox(height: 2),
            Text(keepWords(caption!), style: AppText.caption),
          ],
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

/// 한 권역의 기본(진한 강조색) + 우대(연한 강조색) 막대. 0부터 그려 차이를 부풀리지 않는다.
class _RateBar extends StatelessWidget {
  const _RateBar({
    required this.group,
    required this.scale,
    required this.easy,
  });

  final StatsGroup group;
  final double scale;
  final bool easy;

  @override
  Widget build(BuildContext context) {
    final base = group.baseAvg ?? group.maxAvg!;
    final max = group.maxAvg!;
    final text = easy
        ? '그냥 ${pct(base)}% · 최대 ${pct(max)}%'
        : '기본 ${pct(base)}% · 최대 ${pct(max)}%';
    return Semantics(
      label: '${group.label} ${group.n}개, $text',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 좁은 화면·큰 글씨에서는 숫자가 다음 줄로 내려간다
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 8,
              runSpacing: 2,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: group.label,
                        style: AppText.label.copyWith(fontSize: 15),
                      ),
                      TextSpan(text: '  ${group.n}개', style: AppText.caption),
                    ],
                  ),
                ),
                Text(
                  text,
                  style: AppText.caption.copyWith(color: AppColors.textSub),
                ),
              ],
            ),
            const SizedBox(height: 6),
            LayoutBuilder(
              builder: (context, c) {
                final w = c.maxWidth;
                return Stack(
                  children: [
                    Container(
                      height: 10,
                      width: w,
                      decoration: BoxDecoration(
                        color: AppColors.fill,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    Container(
                      height: 10,
                      width: w * (max / scale),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.28),
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    Container(
                      height: 10,
                      width: w * (base / scale),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.easy});

  final bool easy;

  Widget _dot(Color c) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3)),
  );

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Wrap(
        spacing: 14,
        runSpacing: 4,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dot(AppColors.accent),
              const SizedBox(width: 6),
              Text(easy ? '그냥 받는 이자' : '기본 금리', style: AppText.caption),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dot(AppColors.accent.withValues(alpha: 0.28)),
              const SizedBox(width: 6),
              Text(easy ? '조건 채우면 더' : '우대 금리', style: AppText.caption),
            ],
          ),
        ],
      ),
    );
  }
}

/// 시중 평균보다 기본 금리가 높거나 같은 상품: 10개 중 몇 개
class _ShareRow extends StatelessWidget {
  const _ShareRow({required this.v, required this.easy});

  final VersusMarket v;
  final bool easy;

  @override
  Widget build(BuildContext context) {
    final ten = outOfTen(v.aboveShare);
    final text = '10개 중 $ten개';
    return Semantics(
      label: '${v.label}, 평균 ${pct(v.marketRate)}%보다 높은 상품 $text',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            SizedBox(
              width: 104,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(v.label, style: AppText.label.copyWith(fontSize: 15)),
                  Text('평균 ${pct(v.marketRate)}%', style: AppText.caption),
                ],
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  for (var i = 0; i < 10; i++)
                    Expanded(
                      child: Container(
                        height: 14,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        decoration: BoxDecoration(
                          color: i < ten ? AppColors.accent : AppColors.fill,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            // 한 줄로: 좁은 화면·큰 글씨에서는 줄바꿈 대신 조금 작게
            SizedBox(
              width: 76,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  text,
                  maxLines: 1,
                  style: AppText.caption.copyWith(
                    color: AppColors.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompareLine extends StatelessWidget {
  const _CompareLine({
    required this.label,
    required this.picked,
    required this.all,
  });

  final String label;
  final double? picked;
  final double? all;

  @override
  Widget build(BuildContext context) {
    if (picked == null || all == null) return const SizedBox.shrink();
    final higher = picked! > all!;
    Widget value(String text, Color color) => SizedBox(
      width: 72,
      child: Align(
        alignment: Alignment.centerRight,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(text, style: AppText.figureSmall.copyWith(color: color)),
        ),
      ),
    );
    return Semantics(
      label: '$label, 추천 목록 ${pct(picked!)}%, 전체 ${pct(all!)}%',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: AppText.body.copyWith(fontSize: 15)),
            ),
            value(
              '${pct(picked!)}%',
              higher ? AppColors.accent : AppColors.text,
            ),
            value('${pct(all!)}%', AppColors.textSub),
          ],
        ),
      ),
    );
  }
}

/// '추천 목록 · 전체' 머리글 (_CompareLine의 두 칸과 줄을 맞춘다)
class _CompareHeader extends StatelessWidget {
  const _CompareHeader();

  @override
  Widget build(BuildContext context) {
    Widget head(String t) => SizedBox(
      width: 72,
      child: Text(t, textAlign: TextAlign.right, style: AppText.caption),
    );
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(children: [const Spacer(), head('추천 목록'), head('전체')]),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColors.textMuted),
            const SizedBox(height: 12),
            Text(title, style: AppText.heading, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              keepWords(message),
              style: AppText.body,
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 20),
              AppButton(
                label: actionLabel!,
                onPressed: onAction,
                tone: ButtonTone.neutral,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
