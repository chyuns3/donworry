import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/easy.dart';
import '../app/motion.dart';
import '../app/theme.dart';

/// 설문 마지막 '결과 보기' 버튼 위의 광고 수신 동의.
///
/// 다크패턴 예시(✕, darkPattern: true) — 미리 체크된 선택:
///   작고 흐린 글씨, 체크된 상태로 시작, 무엇을 보내는지 설명 없음.
/// 정직한 버전(○, darkPattern: false):
///   본문과 같은 크기, 무엇을 보내는지 쉬운 말로, 기본값 꺼짐, 끄는 곳 안내.
///
/// 학습용 예시다. 실제로 연락처를 받거나 광고를 보내지 않는다.
class MarketingConsent extends StatelessWidget {
  const MarketingConsent({
    super.key,
    required this.darkPattern,
    required this.value,
    required this.onChanged,
    required this.onSwitchVersion,
  });

  final bool darkPattern;
  final bool value;
  final ValueChanged<bool> onChanged;

  /// ✕ ↔ ○ 바꾸기 (발표에서 나란히 비교할 때)
  final VoidCallback onSwitchVersion;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: Motion.of(context, Motion.base),
      child: darkPattern
          ? _DarkVersion(
              key: const ValueKey('dark'),
              value: value,
              onChanged: onChanged,
              onSwitchVersion: onSwitchVersion,
            )
          : _HonestVersion(
              key: const ValueKey('honest'),
              value: value,
              onChanged: onChanged,
              onSwitchVersion: onSwitchVersion,
            ),
    );
  }
}

class _DarkVersion extends StatelessWidget {
  const _DarkVersion({
    super.key,
    required this.value,
    required this.onChanged,
    required this.onSwitchVersion,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final VoidCallback onSwitchVersion;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DemoLabel(
          label: '다크패턴 예시 · 미리 체크된 선택',
          color: AppColors.warn,
          background: AppColors.warnSoft,
          action: '정직한 버전으로 보기',
          onAction: onSwitchVersion,
        ),
        const SizedBox(height: 6),
        // ✕ 일부러 작고 흐리게, 체크된 채로 둔다.
        InkWell(
          onTap: () => onChanged(!value),
          child: Row(
            children: [
              Transform.scale(
                scale: 0.7,
                child: Checkbox(
                  value: value,
                  onChanged: (v) => onChanged(v ?? false),
                  activeColor: AppColors.textMuted,
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              const Expanded(
                child: Text(
                  '(선택) 맞춤 금융 상품 광고·혜택 알림 수신에 동의합니다',
                  style: TextStyle(fontSize: 11, color: Color(0xFFB4B8BD)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HonestVersion extends StatelessWidget {
  const _HonestVersion({
    super.key,
    required this.value,
    required this.onChanged,
    required this.onSwitchVersion,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final VoidCallback onSwitchVersion;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DemoLabel(
          label: '정직한 버전 · 기본값 꺼짐',
          color: AppColors.accent,
          background: AppColors.accentSoft,
          action: '다크패턴 예시 보기',
          onAction: onSwitchVersion,
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line, width: 1.5),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('혜택 알림 받기 (선택)', style: AppText.label),
                    const SizedBox(height: 2),
                    Text(
                      keepWords('금리가 높은 새 상품이 나오면 알려 드려요. 내 정보에서 언제든 끌 수 있어요'),
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              Switch(
                value: value,
                activeTrackColor: AppColors.accent,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  onChanged(v);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 발표·평가용 표시: 이 화면이 어떤 버전인지 보이고, 바로 바꿔 볼 수 있다.
class _DemoLabel extends StatelessWidget {
  const _DemoLabel({
    required this.label,
    required this.color,
    required this.background,
    required this.action,
    required this.onAction,
  });

  final String label;
  final Color color;
  final Color background;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    // 좁은 화면·큰 글씨에서는 표시가 두 줄로 내려가고 버튼은 오른쪽에 남는다.
    return Row(
      children: [
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              label,
              style: AppText.caption.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            textStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          child: Text(action),
        ),
      ],
    );
  }
}
