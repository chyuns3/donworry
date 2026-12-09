import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/easy.dart';
import '../app/motion.dart';
import '../app/theme.dart';
import 'buttons.dart';

/// 설문 선택지. 고르면 배경·테두리·체크가 부드럽게 바뀐다.
class OptionTile extends StatelessWidget {
  const OptionTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duration = Motion.of(context, Motion.base);
    return Semantics(
      button: true,
      selected: selected,
      child: PressScale(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: AnimatedContainer(
            duration: duration,
            curve: Motion.curve,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            decoration: BoxDecoration(
              color: selected ? AppColors.accentSoft : AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? AppColors.accent : AppColors.line,
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: AnimatedDefaultTextStyle(
                    duration: duration,
                    style: AppText.label.copyWith(
                      color: selected ? AppColors.accent : AppColors.text,
                      fontWeight:
                          selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                    child: Text(keepWords(label)),
                  ),
                ),
                const SizedBox(width: 12),
                AnimatedSwitcher(
                  duration: duration,
                  transitionBuilder: (child, animation) => ScaleTransition(
                    scale: animation,
                    child: FadeTransition(opacity: animation, child: child),
                  ),
                  child: selected
                      ? const Icon(
                          Icons.check_circle,
                          key: ValueKey(true),
                          color: AppColors.accent,
                          size: 22,
                        )
                      : const Icon(
                          Icons.circle_outlined,
                          key: ValueKey(false),
                          color: AppColors.lineStrong,
                          size: 22,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
