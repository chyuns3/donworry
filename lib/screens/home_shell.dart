import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/motion.dart';
import 'my_info_screen.dart';
import 'recommend_screen.dart';
import 'tools_screen.dart';

/// 진단 뒤의 기본 화면. 엄지가 닿는 아래쪽 탭 세 개.
/// Stateful: 지금 고른 탭과 탭 전환 애니메이션 컨트롤러를 들고 있어서
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell>
    with SingleTickerProviderStateMixin {
  int _index = 0;
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: Motion.base, value: 1);
  late final Animation<double> _fade =
      CurvedAnimation(parent: _controller, curve: Motion.curve);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _select(int i) {
    if (i == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = i);
    if (Motion.reduced(context)) return;
    _controller.forward(from: 0);
  }

  static const _pages = [RecommendScreen(), ToolsScreen(), MyInfoScreen()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack: 탭마다 스크롤 위치와 상태는 남기고, 지금 탭만 그리고 누를 수 있다.
      // 탭을 바꿀 때마다 새 탭이 살짝 떠오르며 나타난다.
      body: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.01), end: Offset.zero)
              .animate(_fade),
          child: IndexedStack(index: _index, children: _pages),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            selectedIcon: Icon(Icons.savings),
            label: '추천',
          ),
          NavigationDestination(
            icon: Icon(Icons.handyman_outlined),
            selectedIcon: Icon(Icons.handyman),
            label: '도구',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: '내 정보',
          ),
        ],
      ),
    );
  }
}
