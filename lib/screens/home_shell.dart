import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/motion.dart';
import 'my_info_screen.dart';
import 'recommend_screen.dart';
import 'tools_screen.dart';

/// 진단 뒤의 기본 화면. 엄지가 닿는 아래쪽 탭 세 개.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _pages = [RecommendScreen(), ToolsScreen(), MyInfoScreen()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          for (var i = 0; i < _pages.length; i++)
            IgnorePointer(
              ignoring: i != _index,
              child: ExcludeSemantics(
                excluding: i != _index,
                child: AnimatedOpacity(
                  opacity: i == _index ? 1 : 0,
                  duration: Motion.of(context, Motion.base),
                  curve: Motion.curve,
                  child: _pages[i],
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          HapticFeedback.selectionClick();
          setState(() => _index = i);
        },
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
