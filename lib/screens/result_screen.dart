import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app/easy.dart';
import '../app/motion.dart';
import '../app/theme.dart';
import '../models/profile.dart';
import '../viewmodels/profile_provider.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import 'home_shell.dart';
import 'survey_screen.dart';

/// Stateful: "분석 중" 잠깐 보여 준 뒤 결과를 드러내는 타이머 상태가 있어서
class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _revealed = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() => _revealed = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>().profile;
    // '처음부터 다시 하기'로 지운 직후, 화면이 바뀌는 동안에는 빈 화면으로 둔다.
    if (profile == null) return const SizedBox.shrink();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: Motion.of(context, Motion.slow),
                switchInCurve: Motion.curve,
                child: _revealed
                    ? _ResultBody(key: const ValueKey('result'), profile: profile)
                    : const _Analyzing(key: ValueKey('analyzing')),
              ),
            ),
            AnimatedOpacity(
              opacity: _revealed ? 1 : 0,
              duration: Motion.of(context, Motion.base),
              child: BottomCta(
                children: [
                  AppButton(
                    label: '나에게 맞는 상품 보기',
                    onPressed: _revealed
                        ? () => Navigator.of(context).pushAndRemoveUntil(
                              fadeRoute<void>(const HomeShell()),
                              (_) => false,
                            )
                        : null,
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: _revealed
                        ? () => Navigator.of(context).pushReplacement(
                              fadeRoute<void>(const SurveyScreen()),
                            )
                        : null,
                    child: const Text('다시 답할래요'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Analyzing extends StatelessWidget {
  const _Analyzing({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.accent,
            ),
          ),
          SizedBox(height: 20),
          Text('답변을 살펴보고 있어요', style: AppText.heading),
        ],
      ),
    );
  }
}

class _ResultBody extends StatelessWidget {
  const _ResultBody({super.key, required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final type = profile.type;
    final easy = EasyMode.of(context);
    final notes = [
      ...profile.notes,
      if (profile.isSenior) '쉬운 말로 바꾸고 글씨를 크게 키웠어요. 내 정보에서 바꿀 수 있어요',
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.6, end: 1),
          duration: Motion.of(context, Motion.slow),
          curve: Curves.easeOutBack,
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, alignment: Alignment.centerLeft, child: child),
          child: const Align(
            alignment: Alignment.centerLeft,
            child: Icon(Icons.check_circle, color: AppColors.accent, size: 44),
          ),
        ),
        const SizedBox(height: 20),
        const FadeSlideIn(child: Text('나의 투자 성향은', style: AppText.body)),
        const SizedBox(height: 4),
        FadeSlideIn(
          delay: const Duration(milliseconds: 60),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: type.label,
                  style: const TextStyle(color: AppColors.accent),
                ),
                const TextSpan(text: '이에요'),
              ],
            ),
            style: AppText.title.copyWith(fontSize: 30),
          ),
        ),
        const SizedBox(height: 8),
        FadeSlideIn(
          delay: const Duration(milliseconds: 120),
          child: Text(keepWords(easy ? type.easySummary : type.summary), style: AppText.body),
        ),
        if (notes.isNotEmpty) ...[
          const SizedBox(height: 20),
          for (final note in notes)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FadeSlideIn(
                delay: const Duration(milliseconds: 180),
                child: AppCard(
                  color: AppColors.fill,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline, size: 18, color: AppColors.textSub),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          keepWords(note),
                          style: AppText.caption.copyWith(
                            color: AppColors.textSub,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
        const SizedBox(height: 20),
        FadeSlideIn(
          delay: const Duration(milliseconds: 240),
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  say(context, '이렇게 나눠 담아 보세요', '이렇게 나눠 넣어 보세요'),
                  style: AppText.heading,
                ),
                const SizedBox(height: 16),
                Semantics(
                  label: '나눠 담는 비율: ${type.allocation.map((a) => '${easy ? allocationEasyName(a.$1) : a.$1} ${a.$2}%').join(', ')}',
                  excludeSemantics: true,
                  child: _AllocationBar(items: type.allocation),
                ),
                const SizedBox(height: 16),
                for (final item in type.allocation)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: AppColors.risk(item.$3),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            easy ? allocationEasyName(item.$1) : item.$1,
                            style: AppText.label,
                          ),
                        ),
                        Text('${item.$2}%', style: AppText.figureSmall),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          say(context, '정보 제공 목적이며 투자 권유가 아니에요',
              '알려 드리기만 해요. 가입하라고 권하는 게 아니에요'),
          style: AppText.caption,
        ),
      ],
    );
  }
}

/// 비율 항목 이름을 쉬운 말로
String allocationEasyName(String name) => switch (name) {
      '예금·적금' => '은행 예금·적금',
      '채권형' => '나라에 빌려주는 투자',
      '지수 ETF' => '여러 회사에 나눠 투자',
      '주식' => '회사 한 곳에 투자',
      _ => name,
    };

/// 비율 막대: 왼쪽에서 오른쪽으로 차오른다.
class _AllocationBar extends StatelessWidget {
  const _AllocationBar({required this.items});

  final List<(String, int, int)> items;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.of(context, const Duration(milliseconds: 800)),
      curve: Motion.curve,
      builder: (context, t, _) => ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Container(
          height: 14,
          color: AppColors.fill,
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: t,
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(width: 2),
                  Expanded(
                    flex: items[i].$2,
                    child: Container(color: AppColors.risk(items[i].$3)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
