import 'package:flutter/material.dart';

import '../app/theme.dart';
import 'buttons.dart';

/// 위험이 큰 상품을 열기 전 한 번 확인한다.
/// 다크패턴 점검: 두 버튼은 같은 크기·같은 무게. 어느 쪽도 작거나 흐리게 만들지 않는다.
/// 거절('돌아가기')은 빨강 글씨로 구분만 한다 (크기·굵기는 같음).
/// [aboveProfileLabel]가 있으면 '내 성향(○○형)보다 위험해서 추천하지 않은 상품'이라고 먼저 알린다.
Future<bool> confirmHighRisk(BuildContext context, {String? aboveProfileLabel}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline, color: AppColors.warn, size: 28),
            const SizedBox(height: 12),
            Text(
              aboveProfileLabel == null
                  ? '원금을 크게 잃을 수 있는 상품이에요'
                  : '내 성향보다 위험한 상품이에요',
              style: AppText.heading,
            ),
            const SizedBox(height: 8),
            Text(
              aboveProfileLabel == null
                  ? '이 상품은 값이 크게 오르내려요. 곧 써야 할 돈이나 비상금은 넣지 않는 게 좋아요.'
                  : '진단 결과($aboveProfileLabel)보다 위험해서 추천하지 않은 상품이에요. '
                      '곧 써야 할 돈이나 비상금은 넣지 않는 게 좋아요.',
              style: AppText.body,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: '돌아가기',
                    tone: ButtonTone.danger,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppButton(
                    label: '알고 볼게요',
                    tone: ButtonTone.neutral,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}
