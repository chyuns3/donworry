import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/easy.dart';
import '../app/motion.dart';
import '../app/theme.dart';
import '../logic/glossary.dart';
import '../widgets/common.dart';

/// 어려운 말 풀이: 말을 누르면 그 자리에서 풀이가 펼쳐진다. 찾기 칸으로 거를 수 있다.
/// Stateful: 찾기 칸 글자와 펼친 말이 이 화면 안에서만 바뀌어서
class GlossaryScreen extends StatefulWidget {
  const GlossaryScreen({super.key, this.highlight});

  /// 상세 화면에서 열 때 먼저 펼쳐 둘 말
  final String? highlight;

  @override
  State<GlossaryScreen> createState() => _GlossaryScreenState();
}

class _GlossaryScreenState extends State<GlossaryScreen> {
  final _query = TextEditingController();
  late final Set<String> _open = {?widget.highlight};

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.text.trim();
    final terms = q.isEmpty
        ? glossary
        : glossary
            .where((t) => t.word.contains(q) || t.meaning.contains(q))
            .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('어려운 말 풀이', style: AppText.label)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          TextField(
            controller: _query,
            style: AppText.label,
            decoration: InputDecoration(
              hintText: '찾는 말 (예: 세후)',
              hintStyle: AppText.label.copyWith(color: AppColors.textMuted),
              prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
              suffixIcon: q.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, color: AppColors.textMuted),
                      tooltip: '지우기',
                      onPressed: _query.clear,
                    ),
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: Motion.of(context, Motion.base),
            child: terms.isEmpty
                ? Padding(
                    key: const ValueKey('empty'),
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      '"$q"에 맞는 말이 없어요',
                      style: AppText.body,
                      textAlign: TextAlign.center,
                    ),
                  )
                : Column(
                    key: const ValueKey('list'),
                    children: [
                      for (final t in terms)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _TermTile(
                            term: t,
                            open: _open.contains(t.word),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                if (!_open.remove(t.word)) _open.add(t.word);
                              });
                            },
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _TermTile extends StatelessWidget {
  const _TermTile({required this.term, required this.open, required this.onTap});

  final Term term;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duration = Motion.of(context, Motion.base);
    return Semantics(
      button: true,
      expanded: open,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(term.word, style: AppText.label)),
                    AnimatedRotation(
                      turns: open ? 0.5 : 0,
                      duration: duration,
                      curve: Motion.curve,
                      child: const Icon(Icons.expand_more, color: AppColors.textMuted),
                    ),
                  ],
                ),
                AnimatedSize(
                  duration: duration,
                  curve: Motion.curve,
                  alignment: Alignment.topCenter,
                  child: open
                      ? Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                keepWords(term.meaning),
                                style: AppText.body.copyWith(color: AppColors.text),
                              ),
                              const SizedBox(height: 8),
                              AppCard(
                                color: AppColors.fill,
                                padding: const EdgeInsets.all(12),
                                child: Text(
                                  keepWords('예) ${term.example}'),
                                  style: AppText.body.copyWith(fontSize: 15),
                                ),
                              ),
                            ],
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
