import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app/motion.dart';
import '../app/theme.dart';
import '../viewmodels/profile_provider.dart';

/// 화면 위쪽의 작은 '쉬운 말' 버튼. 설문이나 목록을 보다가 바로 켜고 끈다.
class EasyToggleButton extends StatelessWidget {
  const EasyToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProfileProvider>();
    final on = provider.easyMode;
    return Semantics(
      button: true,
      toggled: on,
      label: '쉬운 말과 큰 글씨로 보기',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: TextButton(
          onPressed: () {
            HapticFeedback.selectionClick();
            provider.setEasyMode(!on);
          },
          style: TextButton.styleFrom(
            backgroundColor: on ? AppColors.accentSoft : AppColors.fill,
            foregroundColor: on ? AppColors.accent : AppColors.textSub,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            minimumSize: const Size(0, 36),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          child: AnimatedSwitcher(
            duration: Motion.of(context, Motion.fast),
            child: Text(
              on ? '쉬운 말 켜짐' : '쉬운 말로',
              key: ValueKey(on),
            ),
          ),
        ),
      ),
    );
  }
}
