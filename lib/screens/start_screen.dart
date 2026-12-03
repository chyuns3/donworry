import 'package:flutter/material.dart';

import '../app/motion.dart';
import '../app/theme.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import 'survey_screen.dart';

class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  static const _steps = [
    ('내 성향 알아보기', '손실을 얼마나 견딜 수 있는지 확인해요'),
    ('맞는 상품 고르기', '내 성향보다 위험한 상품은 빼고 보여 드려요'),
    ('받을 돈 계산하기', '세금까지 뺀 실제 이자를 알려 드려요'),
  ];

  @override
  Widget build(BuildContext context) {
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
                  const FadeSlideIn(
                    delay: Duration(milliseconds: 60),
                    child: Text(
                      '내 성향에 맞는 금융 상품,\n3분이면 찾을 수 있어요',
                      style: AppText.title,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const FadeSlideIn(
                    delay: Duration(milliseconds: 120),
                    child: Text(
                      '질문 7개에 답하면 원금을 지켜야 하는지, 조금 더 불려도 되는지 알려 드려요',
                      style: AppText.body,
                    ),
                  ),
                  const SizedBox(height: 40),
                  for (var i = 0; i < _steps.length; i++)
                    FadeSlideIn(
                      delay: Duration(milliseconds: 220 + 70 * i),
                      child: _StepRow(
                        number: i + 1,
                        title: _steps[i].$1,
                        description: _steps[i].$2,
                      ),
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
                const Text(
                  '정보 제공 목적이며 투자 권유가 아니에요',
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
                Text(title, style: AppText.label),
                const SizedBox(height: 2),
                Text(description, style: AppText.caption.copyWith(fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
