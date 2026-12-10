import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/easy.dart';
import '../app/motion.dart';
import '../app/theme.dart';
import '../logic/fraud.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import '../widgets/option_tile.dart';

/// 사기 의심 체크: 들은 말을 고르고(한 화면), 확인하면 같은 자리에서 결과로 바뀐다.
/// Stateful: 고른 말과 결과 보기 여부가 이 화면 안에서만 바뀌어서
class FraudCheckScreen extends StatefulWidget {
  const FraudCheckScreen({super.key});

  @override
  State<FraudCheckScreen> createState() => _FraudCheckScreenState();
}

class _FraudCheckScreenState extends State<FraudCheckScreen> {
  final Set<String> _picked = {};
  bool _showResult = false;

  void _check() {
    final level = FraudCheck.judge(_picked.length);
    if (level == FraudLevel.clear) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.heavyImpact();
    }
    setState(() => _showResult = true);
  }

  void _reset() {
    setState(() {
      _picked.clear();
      _showResult = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final count = _picked.length;
    return PopScope(
      canPop: !_showResult,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _showResult = false);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('사기인지 확인하기', style: AppText.label),
        ),
        body: Column(
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: Motion.of(context, Motion.slow),
                switchInCurve: Motion.curve,
                child: _showResult
                    ? _ResultView(
                        key: const ValueKey('result'),
                        picked: fraudSignals
                            .where((s) => _picked.contains(s.id))
                            .toList(),
                      )
                    : _Checklist(
                        key: const ValueKey('list'),
                        picked: _picked,
                        onToggle: (id) => setState(() {
                          if (!_picked.remove(id)) _picked.add(id);
                        }),
                      ),
              ),
            ),
            BottomCta(
              children: [
                if (_showResult)
                  AppButton(
                    label: '다시 확인하기',
                    tone: ButtonTone.neutral,
                    onPressed: _reset,
                  )
                else
                  AppButton(
                    label: count == 0 ? '들은 말이 없어요' : '$count개 골랐어요 · 확인하기',
                    onPressed: _check,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Checklist extends StatelessWidget {
  const _Checklist({super.key, required this.picked, required this.onToggle});

  final Set<String> picked;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: [
        const Text('이런 말을 들었나요?', style: AppText.title),
        const SizedBox(height: 8),
        Text(
          keepWords('전화·문자·단톡방에서 들은 말을 모두 골라 주세요. 고른 내용은 어디에도 보내지 않아요'),
          style: AppText.body,
        ),
        const SizedBox(height: 24),
        for (var i = 0; i < fraudSignals.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FadeSlideIn(
              delay: Duration(milliseconds: 40 * i),
              child: OptionTile(
                label: fraudSignals[i].text,
                selected: picked.contains(fraudSignals[i].id),
                onTap: () => onToggle(fraudSignals[i].id),
              ),
            ),
          ),
      ],
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({super.key, required this.picked});

  final List<FraudSignal> picked;

  @override
  Widget build(BuildContext context) {
    final level = FraudCheck.judge(picked.length);
    final (icon, color, soft, title, message) = switch (level) {
      FraudLevel.clear => (
          Icons.verified_user_outlined,
          AppColors.accent,
          AppColors.accentSoft,
          '흔한 사기 신호는 없어요',
          '그래도 처음 보는 사람에게 돈을 보내기 전에는 한 번 더 물어보세요',
        ),
      FraudLevel.caution => (
          Icons.error_outline,
          AppColors.risk(3),
          const Color(0xFFFBF3E0),
          '한 번 의심해 보세요',
          '사기에서 자주 나오는 말이 하나 있어요. 돈을 보내기 전에 꼭 확인하세요',
        ),
      FraudLevel.danger => (
          Icons.gpp_maybe_outlined,
          AppColors.warn,
          AppColors.warnSoft,
          '사기일 가능성이 커요',
          '돈을 보내지 말고 전화를 끊으세요. 아래 번호로 먼저 물어보세요',
        ),
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: [
        Semantics(
          liveRegion: true,
          child: AppCard(
            color: soft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.6, end: 1),
                  duration: Motion.of(context, Motion.slow),
                  curve: Curves.easeOutBack,
                  builder: (context, scale, child) => Transform.scale(
                    scale: scale,
                    alignment: Alignment.centerLeft,
                    child: child,
                  ),
                  child: Icon(icon, color: color, size: 40),
                ),
                const SizedBox(height: 12),
                Text(title, style: AppText.title.copyWith(color: color)),
                const SizedBox(height: 6),
                Text(keepWords(message), style: AppText.body.copyWith(color: AppColors.text)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        const Text('여기에 물어보세요', style: AppText.heading),
        const SizedBox(height: 12),
        for (final c in fraudContacts)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Row(
                children: [
                  SizedBox(
                    width: 72,
                    child: Text(
                      c.$1,
                      style: AppText.figure.copyWith(color: AppColors.accent),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.$2, style: AppText.label),
                        Text(keepWords(c.$3), style: AppText.caption.copyWith(fontSize: 14)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (picked.isNotEmpty) ...[
          const SizedBox(height: 24),
          const Text('왜 의심해야 하나요?', style: AppText.heading),
          const SizedBox(height: 12),
          for (var i = 0; i < picked.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FadeSlideIn(
                delay: Duration(milliseconds: 120 + 60 * i),
                child: AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(keepWords('"${picked[i].text}"'), style: AppText.label),
                      const SizedBox(height: 4),
                      Text(keepWords(picked[i].why), style: AppText.body.copyWith(fontSize: 15)),
                    ],
                  ),
                ),
              ),
            ),
        ],
        const SizedBox(height: 8),
        const Text(
          '앱이 전화를 대신 걸거나 고른 내용을 보내지 않아요.',
          style: AppText.caption,
        ),
      ],
    );
  }
}
