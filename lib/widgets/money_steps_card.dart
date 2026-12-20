import 'package:flutter/material.dart';

import '../app/easy.dart';
import '../app/format.dart';
import '../app/motion.dart';
import '../app/theme.dart';
import '../logic/money_steps.dart';
import '../models/profile.dart';
import '../screens/goal_screen.dart';
import 'common.dart';
import 'piggy_bank.dart';

/// 돈 모으는 순서 3단계와 지금 단계. 돼지 저금통이 단계만큼 차고, 선이 지금 단계까지 차오른다.
class MoneyStepsCard extends StatelessWidget {
  const MoneyStepsCard({super.key, required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final easy = EasyMode.of(context);
    final now = MoneySteps.current(profile);
    final step = moneySteps[now];

    return Semantics(
      container: true,
      label: '돈 모으는 순서 ${moneySteps.length}단계 중 ${now + 1}단계, '
          '${easy ? step.easyTitle : step.title}',
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PiggyBank(level: (now + 1) / moneySteps.length),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(say(context, '돈 모으는 순서', '돈은 이 순서로 모아요'),
                          style: AppText.caption),
                      const SizedBox(height: 4),
                      Text(
                        keepWords('지금은 ${now + 1}단계 · ${easy ? step.easyTitle : step.title}'),
                        style: AppText.heading,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ExcludeSemantics(child: _Stepper(current: now, easy: easy)),
            const SizedBox(height: 14),
            Text(
              keepWords(easy ? step.easyDescription : step.description),
              style: AppText.body.copyWith(fontSize: 15),
            ),
            if (now == 0) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    fadeRoute<void>(
                      GoalScreen(
                        initialTarget: MoneySteps.emergencyTarget,
                        initialMonths: 12,
                        note: '한 달 생활비를 ${manWon(MoneySteps.monthlyLiving)}으로 보고 '
                            '석 달 치를 목표로 넣었어요. 금액을 눌러 바꿀 수 있어요',
                      ),
                    ),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.accentSoft,
                    foregroundColor: AppColors.accent,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  icon: const Icon(Icons.flag_outlined, size: 18),
                  label: Text(say(context, '비상금 모으기 계산', '비상금 얼마씩 모을지 보기')),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.current, required this.easy});

  final int current;
  final bool easy;

  @override
  Widget build(BuildContext context) {
    final count = moneySteps.length;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: current / (count - 1)),
      duration: Motion.of(context, const Duration(milliseconds: 700)),
      curve: Motion.curve,
      builder: (context, progress, _) => Column(
        children: [
          SizedBox(
            height: 24,
            child: LayoutBuilder(
              builder: (context, box) {
                final dot = 24.0;
                final span = box.maxWidth - dot;
                return Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    Positioned(
                      left: dot / 2,
                      right: dot / 2,
                      child: Container(height: 3, color: AppColors.fill),
                    ),
                    Positioned(
                      left: dot / 2,
                      width: span * progress,
                      child: Container(height: 3, color: AppColors.accent),
                    ),
                    for (var i = 0; i < count; i++)
                      Positioned(
                        left: span * i / (count - 1),
                        child: _Dot(
                          index: i,
                          reached: progress * (count - 1) >= i - 0.01,
                          current: i == current,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < count; i++)
                Expanded(
                  child: Text(
                    easy ? moneySteps[i].easyTitle : moneySteps[i].title,
                    textAlign: i == 0
                        ? TextAlign.left
                        : i == count - 1
                            ? TextAlign.right
                            : TextAlign.center,
                    style: AppText.caption.copyWith(
                      fontSize: 12,
                      color: i == current ? AppColors.text : AppColors.textMuted,
                      fontWeight: i == current ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.index, required this.reached, required this.current});

  final int index;
  final bool reached;
  final bool current;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: Motion.of(context, Motion.base),
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: reached ? AppColors.accent : AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(
          color: reached ? AppColors.accent : AppColors.lineStrong,
          width: 2,
        ),
        boxShadow: current
            ? [
                BoxShadow(
                  color: AppColors.accent.withValues(alpha: 0.25),
                  blurRadius: 0,
                  spreadRadius: 4,
                ),
              ]
            : null,
      ),
      child: reached && !current
          ? const Icon(Icons.check, size: 14, color: Colors.white)
          : Text(
              '${index + 1}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: reached ? Colors.white : AppColors.textMuted,
              ),
            ),
    );
  }
}
