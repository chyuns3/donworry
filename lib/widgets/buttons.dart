import 'package:flutter/material.dart';

import '../app/motion.dart';
import '../app/theme.dart';

/// 누르는 동안 살짝 작아져서 눌렸다는 걸 손끝으로 느끼게 한다.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool down) {
    if (!widget.enabled || _down == down) return;
    setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: Motion.of(context, Motion.fast),
        curve: Motion.curve,
        child: widget.child,
      ),
    );
  }
}

/// primary: 하려는 일(강조색), neutral: 다른 길(회색), danger: 거절·빼기·지우기(빨강)
enum ButtonTone { primary, neutral, danger }

/// 화면 아래에 크게 놓는 버튼. 비활성일 때는 회색으로 바뀐다.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.tone = ButtonTone.primary,
    this.height = 56,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonTone tone;
  final double height;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (tone) {
      ButtonTone.primary => (AppColors.accent, Colors.white),
      ButtonTone.neutral => (AppColors.fill, AppColors.text),
      ButtonTone.danger => (AppColors.warnSoft, AppColors.warn),
    };
    return PressScale(
      enabled: onPressed != null,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: background,
            foregroundColor: foreground,
            disabledBackgroundColor: AppColors.fill,
            disabledForegroundColor: AppColors.textMuted,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            textStyle: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
            animationDuration: Motion.base,
          ),
          child: AnimatedSwitcher(
            duration: Motion.of(context, Motion.fast),
            child: Text(label, key: ValueKey(label)),
          ),
        ),
      ),
    );
  }
}

/// 엄지가 닿는 화면 아래 영역. 키보드가 올라오면 함께 올라간다.
class BottomCta extends StatelessWidget {
  const BottomCta({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}
