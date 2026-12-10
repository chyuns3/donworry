import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app/easy.dart';
import '../app/format.dart';
import '../app/motion.dart';
import '../app/theme.dart';
import '../logic/recommender.dart';
import '../models/product.dart';
import '../models/profile.dart';
import '../viewmodels/product_provider.dart';
import '../viewmodels/profile_provider.dart';
import '../widgets/amount_sheet.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import 'product_detail_screen.dart';

/// 목표에서 거꾸로 계산: "언제까지 얼마"를 고르면 매달 넣을 돈과 맞는 적금을 알려 준다.
/// Stateful: 목표 금액과 기간을 이 화면에서 바꾸고 바로 다시 계산해서
class GoalScreen extends StatefulWidget {
  const GoalScreen({super.key, this.initialTarget, this.initialMonths, this.note});

  /// 돈 모으는 순서의 '비상금 모으기'처럼 목표를 미리 채워 열 때
  final int? initialTarget;
  final int? initialMonths;

  /// 미리 채운 목표가 어디서 왔는지 한 줄 (예: 생활비 200만 원 × 3달)
  final String? note;

  @override
  State<GoalScreen> createState() => _GoalScreenState();
}

class _GoalScreenState extends State<GoalScreen> {
  static const _periods = [12, 24, 36];

  late int _target = widget.initialTarget ?? 10000000;
  late int _months = widget.initialMonths ?? 24;

  Future<void> _editTarget() async {
    final value = await showAmountSheet(
      context,
      initial: _target,
      monthly: false,
      title: say(context, '목표 금액을 정해 주세요', '얼마를 모으고 싶으세요?'),
      max: 100000000,
    );
    if (value != null) setState(() => _target = value);
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>().profile;
    // '처음부터 다시 하기'로 지운 직후, 화면이 바뀌는 동안에는 빈 화면으로 둔다.
    if (profile == null) return const SizedBox.shrink();
    final products = context.watch<ProductProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          say(context, '목표 금액 모으기', '목표만큼 모으기'),
          style: AppText.label,
        ),
      ),
      body: FutureBuilder<List<Product>>(
        future: products.future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: products.reload,
                child: const Text('상품을 불러오지 못했어요 · 다시 불러오기'),
              ),
            );
          }
          final plan = Recommender.planGoal(
            snapshot.data!,
            profile,
            target: _target,
            months: _months,
          );
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Text(
                say(context, '언제까지 얼마를\n모을까요?', '언제까지 얼마를\n모으고 싶으세요?'),
                style: AppText.title,
              ),
              const SizedBox(height: 20),
              if (widget.note != null) ...[
                _Note(text: widget.note!),
                const SizedBox(height: 12),
              ],
              _TargetCard(target: _target, onEdit: _editTarget),
              const SizedBox(height: 12),
              _PeriodPicker(
                periods: _periods,
                value: _months,
                onChanged: (m) {
                  HapticFeedback.selectionClick();
                  setState(() => _months = m);
                },
              ),
              const SizedBox(height: 20),
              if (plan == null)
                AppCard(
                  child: Text(
                    say(context, '가입할 수 있는 적금이 없어요', '들 수 있는 적금이 없어요'),
                    style: AppText.body,
                  ),
                )
              else
                _PlanCard(plan: plan, profile: profile, target: _target),
            ],
          );
        },
      ),
    );
  }
}

class _TargetCard extends StatelessWidget {
  const _TargetCard({required this.target, required this.onEdit});

  final int target;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '목표 금액 ${manWon(target)}, 바꾸기',
      excludeSemantics: true,
      child: PressScale(
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onEdit,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(say(context, '목표 금액', '모을 돈'), style: AppText.caption),
                        const SizedBox(height: 2),
                        CountUpText(
                          value: target,
                          format: (v) => won(v),
                          style: AppText.figure,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '바꾸기',
                    style: AppText.caption.copyWith(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.accent, size: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 기간 고르기: 세 칸 모두 같은 크기·같은 무게
class _PeriodPicker extends StatelessWidget {
  const _PeriodPicker({
    required this.periods,
    required this.value,
    required this.onChanged,
  });

  final List<int> periods;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final duration = Motion.of(context, Motion.base);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.fill,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (final m in periods)
            Expanded(
              child: Semantics(
                button: true,
                selected: m == value,
                label: '${m ~/ 12}년 뒤',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(m),
                  child: AnimatedContainer(
                    duration: duration,
                    curve: Motion.curve,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: m == value ? AppColors.surface : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: AnimatedDefaultTextStyle(
                      duration: duration,
                      style: AppText.label.copyWith(
                        color: m == value ? AppColors.text : AppColors.textMuted,
                        fontWeight: m == value ? FontWeight.w600 : FontWeight.w500,
                      ),
                      child: Text('${m ~/ 12}년 뒤'),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.profile,
    required this.target,
  });

  final GoalPlan plan;
  final Profile profile;
  final int target;

  @override
  Widget build(BuildContext context) {
    final easy = EasyMode.of(context);
    final p = plan.product;
    final result = plan.result;
    final interestShare =
        result.total == 0 ? 0.0 : result.net / result.total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                say(context, '매달 이만큼 넣으면 돼요', '매달 이만큼씩 넣으세요'),
                style: AppText.caption,
              ),
              const SizedBox(height: 4),
              Semantics(
                label: '매달 ${won(plan.monthly)}',
                excludeSemantics: true,
                child: CountUpText(
                  value: plan.monthly,
                  format: (v) => won(v),
                  style: AppText.figure.copyWith(
                    fontSize: 32,
                    color: AppColors.accent,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _SplitBar(interestShare: interestShare),
              const SizedBox(height: 12),
              _Line(
                color: AppColors.lineStrong,
                label: say(context, '${plan.months}개월 동안 넣는 돈', '${plan.months}달 동안 넣는 돈'),
                value: won(result.principal),
              ),
              _Line(
                color: AppColors.accent,
                label: Recommender.isTaxFree(p, profile)
                    ? say(context, '이자 (비과세)', '이자 (세금 없음)')
                    : say(context, '이자 (세후)', '이자 (세금 떼면)'),
                value: '+${won(result.net)}',
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(height: 1, color: AppColors.line),
              ),
              _Line(
                label: say(context, '모이는 돈', '손에 쥐는 돈'),
                value: won(result.total),
                strong: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          button: true,
          label: '${p.name}, ${Recommender.rateText(p, profile, easy: easy)}, 자세히 보기',
          excludeSemantics: true,
          child: PressScale(
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.of(context).push(
                  fadeRoute<void>(ProductDetailScreen(product: p)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              say(context, '이 적금으로 계산했어요', '이 적금으로 계산했어요'),
                              style: AppText.caption,
                            ),
                            const SizedBox(height: 2),
                            Text(p.name, style: AppText.label),
                            Text(
                              '${p.provider} · ${Recommender.rateText(p, profile, easy: easy)}',
                              style: AppText.caption.copyWith(fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.textMuted),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (plan.skipped != null) ...[
          const SizedBox(height: 12),
          _Note(
            text: '${plan.skipped!.name}이 이자는 더 많지만 한 달에 '
                '${manWon(plan.skipped!.maxMonthly!)}까지만 넣을 수 있어서 '
                '${p.name}으로 계산했어요',
          ),
        ],
        if (plan.overLimit) ...[
          const SizedBox(height: 12),
          _Note(
            warn: true,
            text: say(
              context,
              '한 달 한도(${manWon(p.maxMonthly ?? 0)})보다 많이 넣어야 해요. 기간을 늘리거나 목표를 줄여 보세요',
              '한 달에 넣을 수 있는 돈(${manWon(p.maxMonthly ?? 0)})보다 많아요. 기간을 늘리거나 목표를 줄여 보세요',
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text(
          say(
            context,
            '지금 금리가 ${plan.months}개월 동안 그대로라고 보고 단리로 계산했어요. 예시 금리예요.',
            '지금 이자율이 ${plan.months}달 동안 그대로라고 보고 어림한 값이에요. 예시 이자율이에요.',
          ),
          style: AppText.caption,
        ),
      ],
    );
  }
}

/// 넣는 돈과 이자의 비율. 기간을 바꾸면 이자 부분이 부드럽게 늘고 준다.
class _SplitBar extends StatelessWidget {
  const _SplitBar({required this.interestShare});

  final double interestShare;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: interestShare),
        duration: Motion.of(context, Motion.slow),
        curve: Motion.curve,
        builder: (context, share, _) => ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 12,
            // stretch: 자식 없는 ColoredBox가 높이 0으로 그려지지 않게 한다.
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: ((1 - share) * 1000).round(),
                  child: const ColoredBox(color: AppColors.lineStrong),
                ),
                const SizedBox(width: 2),
                Expanded(
                  // 이자가 아주 작아도 보이게 최소 폭을 준다.
                  flex: (share * 1000).round().clamp(12, 1000),
                  child: const ColoredBox(color: AppColors.accent),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.label,
    required this.value,
    this.color,
    this.strong = false,
  });

  final String label;
  final String value;
  final Color? color;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          if (color != null) ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              label,
              style: strong ? AppText.label : AppText.body.copyWith(fontSize: 15),
            ),
          ),
          Text(
            value,
            style: AppText.figureSmall.copyWith(
              fontSize: strong ? 18 : 15,
              color: strong ? AppColors.text : AppColors.textSub,
            ),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text, this.warn = false});

  final String text;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: warn ? AppColors.warnSoft : AppColors.fill,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            size: 18,
            color: warn ? AppColors.warn : AppColors.textSub,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              keepWords(text),
              style: AppText.caption.copyWith(
                color: warn ? AppColors.warn : AppColors.textSub,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
