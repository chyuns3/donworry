import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app/easy.dart';
import '../app/motion.dart';
import '../app/theme.dart';
import '../viewmodels/profile_provider.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import 'survey_screen.dart';

/// Stateless: 쉬운 말 켜기는 ProfileProvider가 가지고, 이 화면은 보여 주기만 해서
class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  static const _steps = [
    ('내 성향 알아보기', '손실을 얼마나 견딜 수 있는지 확인해요',
        '내 마음 알아보기', '돈이 줄어드는 걸 얼마나 참을 수 있는지 물어봐요'),
    ('맞는 상품 고르기', '내 성향보다 위험한 상품은 빼고 보여 드려요',
        '알맞은 곳 고르기', '나한테 너무 위험한 건 빼고 보여 드려요'),
    ('받을 돈 계산하기', '세금까지 뺀 실제 이자를 알려 드려요',
        '받을 돈 계산하기', '세금까지 떼고 손에 쥐는 돈을 알려 드려요'),
  ];

  @override
  Widget build(BuildContext context) {
    final easy = EasyMode.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 56, 24, 24),
                children: [
                  FadeSlideIn(
                    child: Text(
                      '돈워리',
                      style: AppText.label.copyWith(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 60),
                    child: AnimatedSwitcher(
                      duration: Motion.of(context, Motion.base),
                      // 기본은 가운데 정렬이라 짧은 제목이 가운데로 밀린다.
                      layoutBuilder: (current, previous) => Stack(
                        alignment: Alignment.topLeft,
                        children: [...previous, ?current],
                      ),
                      child: Text(
                        say(context, '내 성향에 맞는 금융 상품,\n3분이면 찾을 수 있어요',
                            '나한테 맞는 저축과 투자,\n3분이면 찾아 드려요'),
                        key: ValueKey(easy),
                        style: AppText.title,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 120),
                    child: Text(
                      say(
                        context,
                        '질문 7개에 답하면 원금을 지켜야 하는지, 조금 더 불려도 되는지 알려 드려요',
                        '질문 7개에 답하면, 넣은 돈을 꼭 지켜야 하는지 조금 더 늘려 봐도 되는지 알려 드려요',
                      ),
                      style: AppText.body,
                    ),
                  ),
                  const SizedBox(height: 40),
                  for (var i = 0; i < _steps.length; i++)
                    FadeSlideIn(
                      delay: Duration(milliseconds: 220 + 70 * i),
                      child: _StepRow(
                        number: i + 1,
                        title: easy ? _steps[i].$3 : _steps[i].$1,
                        description: easy ? _steps[i].$4 : _steps[i].$2,
                      ),
                    ),
                  const SizedBox(height: 12),
                  const FadeSlideIn(
                    delay: Duration(milliseconds: 460),
                    child: EasyModeCard(),
                  ),
                ],
              ),
            ),
            BottomCta(
              children: [
                AppButton(
                  label: '시작하기',
                  onPressed: () => Navigator.of(context)
                      .push(fadeRoute<void>(const SurveyScreen())),
                ),
                const SizedBox(height: 10),
                Text(
                  say(context, '정보 제공 목적이며 투자 권유가 아니에요',
                      '알려 드리기만 해요. 가입하라고 권하는 게 아니에요'),
                  style: AppText.caption,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 설문 전에 바로 켤 수 있는 '쉬운 말로 보기'. 켜면 글씨도 함께 커진다.
/// 시작 화면과 내 정보에서 똑같이 쓴다.
/// Stateless: 켜짐 여부는 ProfileProvider에 있어서
class EasyModeCard extends StatelessWidget {
  const EasyModeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProfileProvider>();
    final on = provider.easyMode;
    void toggle() {
      HapticFeedback.selectionClick();
      provider.setEasyMode(!on);
    }

    return Semantics(
      toggled: on,
      button: true,
      label: '쉬운 말과 큰 글씨로 보기',
      excludeSemantics: true,
      child: PressScale(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: toggle,
          child: AnimatedContainer(
            duration: Motion.of(context, Motion.base),
            curve: Motion.curve,
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
            decoration: BoxDecoration(
              color: on ? AppColors.accentSoft : AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: on ? AppColors.accent : AppColors.line,
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: on ? AppColors.surface : AppColors.fill,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '가',
                    style: AppText.heading.copyWith(
                      color: on ? AppColors.accent : AppColors.textSub,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('쉬운 말로 크게 보기', style: AppText.label),
                      const SizedBox(height: 2),
                      AnimatedSwitcher(
                        duration: Motion.of(context, Motion.base),
                        child: Text(
                          on
                              ? '어려운 말을 풀어 쓰고 글씨를 키웠어요'
                              : '어려운 말을 풀어 쓰고 글씨를 키워요',
                          key: ValueKey(on),
                          style: AppText.caption,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: on,
                  activeTrackColor: AppColors.accent,
                  onChanged: (_) => toggle(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.number,
    required this.title,
    required this.description,
  });

  final int number;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.fill,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: AppText.caption.copyWith(
                color: AppColors.textSub,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(keepWords(title), style: AppText.label),
                const SizedBox(height: 2),
                Text(keepWords(description), style: AppText.caption.copyWith(fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
