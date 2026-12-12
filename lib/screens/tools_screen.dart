import 'package:flutter/material.dart';

import '../app/easy.dart';
import '../app/motion.dart';
import '../app/theme.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import 'fraud_check_screen.dart';
import 'glossary_screen.dart';
import 'goal_screen.dart';
import 'share_screen.dart';
import 'stats_screen.dart';

/// 도구 탭: 추천 밖에서 돈 걱정을 덜어 주는 작은 도구들. 카드 하나에 한 가지 일.
/// Stateless: 도구 카드 목록이 고정이고 누르면 다른 화면으로 가기만 해서
class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tools = <_Tool>[
      _Tool(
        icon: Icons.flag_outlined,
        color: AppColors.accent,
        title: say(context, '목표 금액 모으기', '목표만큼 모으기'),
        caption: say(context, '언제까지 얼마를 모을지 정하면 매달 넣을 돈을 알려 드려요',
            '언제까지 얼마를 모을지 고르면, 매달 얼마씩 넣을지 알려 드려요'),
        page: () => const GoalScreen(),
      ),
      _Tool(
        icon: Icons.gpp_maybe_outlined,
        color: AppColors.warn,
        title: '사기인지 확인하기',
        caption: say(context, '들은 말을 고르면 의심할 점을 알려 드려요',
            '전화나 문자로 들은 말이 수상하면 눌러 보세요'),
        page: () => const FraudCheckScreen(),
      ),
      _Tool(
        icon: Icons.family_restroom_outlined,
        color: AppColors.risk(2),
        title: '가족에게 보내기',
        caption: say(context, '진단 결과와 관심 상품을 글로 정리해 복사해요',
            '내 결과를 글로 만들어 드려요. 복사해서 가족에게 보내세요'),
        page: () => const ShareScreen(),
      ),
      _Tool(
        icon: Icons.bar_chart_rounded,
        color: AppColors.accent,
        title: say(context, '숫자로 보는 예금·적금', '예금·적금, 숫자로 보기'),
        caption: say(context, '금감원 상품 전체로 평균 금리와 우대 조건을 세어 봤어요',
            '은행과 저축은행이 보통 이자를 얼마나 주는지 보여 드려요'),
        page: () => const StatsScreen(),
      ),
      _Tool(
        icon: Icons.menu_book_outlined,
        color: AppColors.textSub,
        title: '어려운 말 풀이',
        caption: say(context, '세후, 비과세, ETF 같은 말을 예와 함께 풀어 드려요',
            '모르는 말이 나오면 여기서 찾아보세요'),
        page: () => const GlossaryScreen(),
      ),
    ];

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          const Text('도구', style: AppText.title),
          const SizedBox(height: 4),
          Text(
            say(context, '돈 모으기와 지키기를 도와요', '돈을 모으고 지키는 걸 도와 드려요'),
            style: AppText.body,
          ),
          const SizedBox(height: 24),
          for (var i = 0; i < tools.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FadeSlideIn(
                delay: Duration(milliseconds: 50 * i),
                child: _ToolCard(tool: tools[i]),
              ),
            ),
        ],
      ),
    );
  }
}

class _Tool {
  const _Tool({
    required this.icon,
    required this.color,
    required this.title,
    required this.caption,
    required this.page,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String caption;
  final Widget Function() page;
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({required this.tool});

  final _Tool tool;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${tool.title}. ${tool.caption}',
      excludeSemantics: true,
      child: PressScale(
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.of(context).push(fadeRoute<void>(tool.page())),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 12, 18),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: tool.color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(tool.icon, color: tool.color),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tool.title, style: AppText.label),
                        const SizedBox(height: 2),
                        Text(tool.caption, style: AppText.caption.copyWith(fontSize: 14)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.textMuted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
