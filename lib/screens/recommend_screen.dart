import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/easy.dart';
import '../app/format.dart';
import '../app/motion.dart';
import '../app/theme.dart';
import '../logic/recommender.dart';
import '../models/product.dart';
import '../models/profile.dart';
import '../viewmodels/browse_provider.dart';
import '../viewmodels/product_provider.dart';
import '../viewmodels/profile_provider.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import '../widgets/easy_toggle.dart';
import '../widgets/money_steps_card.dart';
import '../widgets/product_card.dart';
import '../logic/browse.dart';
import 'all_products_screen.dart';
import 'open_product.dart';
import 'search_screen.dart';
import 'survey_screen.dart';

/// 추천 상품 목록. FutureBuilder로 로딩·오류·빈·데이터 4상태를 보여 준다.
/// Stateless: 바뀌는 값(상품·진단)은 모두 Provider에 있고, 이 화면은 읽어서 그리기만 해서
/// (고른 분류와 보여 준 개수는 안쪽 _ProductList가 가진다)
class RecommendScreen extends StatelessWidget {
  const RecommendScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>().profile;
    // '처음부터 다시 하기'로 지운 직후, 화면이 바뀌는 동안에는 빈 화면으로 둔다.
    if (profile == null) return const SizedBox.shrink();
    final products = context.watch<ProductProvider>();
    return SafeArea(
      bottom: false,
      child: FutureBuilder<List<Product>>(
        future: products.future,
        builder: (context, snapshot) {
          final Widget child;
          if (snapshot.connectionState != ConnectionState.done) {
            child = const _LoadingView(key: ValueKey('loading'));
          } else if (snapshot.hasError) {
            child = _MessageView(
              key: const ValueKey('error'),
              icon: Icons.wifi_off_rounded,
              title: '상품을 불러오지 못했어요',
              message: '상품 서버에 연결하지 못했어요. 인터넷 연결을 확인하고 다시 시도해 주세요',
              actionLabel: '다시 불러오기',
              onAction: products.reload,
              secondaryLabel: products.usingSample ? null : '예시 데이터로 보기',
              onSecondary: products.useSample,
            );
          } else {
            final list = Recommender.recommend(snapshot.data!, profile);
            child = list.isEmpty
                ? _MessageView(
                    key: const ValueKey('empty'),
                    icon: Icons.inbox_outlined,
                    title: '지금은 맞는 상품이 없어요',
                    message: '답을 바꾸면 다른 상품을 볼 수 있어요',
                    actionLabel: '다시 진단하기',
                    onAction: () => Navigator.of(context).push(fadeRoute<void>(const SurveyScreen())),
                  )
                : _ProductList(
                    key: const ValueKey('data'),
                    all: snapshot.data!,
                    profile: profile,
                    asOf: products.asOf,
                    isSample: products.isSample,
                    source: products.source,
                  );
          }
          return AnimatedSwitcher(
            duration: Motion.of(context, Motion.base),
            child: child,
          );
        },
      ),
    );
  }
}

/// 분류 버튼 + 나눠 보여 주기.
/// 처음 6개 → 끝에 닿으면 '불러오는 중'을 잠깐 보이고 6개씩 더 → 18개를 넘으면 '더 많은 상품 보기'.
/// (상품은 이미 다 받아 와 있다. 한 번에 길게 늘어놓지 않으려고 나눠 보여 준다.)
/// 고른 분류와 순서는 BrowseProvider가 휴대폰에 기억한다 (다시 열어도 그대로).
/// Stateful: 전체보기와 지금까지 보여 준 개수는 이 화면 안에서만 바뀌어서
class _ProductList extends StatefulWidget {
  const _ProductList({
    super.key,
    required this.all,
    required this.profile,
    required this.asOf,
    required this.isSample,
    required this.source,
  });

  /// 받아 온 상품 전부 (분류·성향으로 거르는 것은 이 화면이 한다)
  final List<Product> all;
  final Profile profile;
  final DateTime asOf;
  final bool isSample;
  final String source;

  @override
  State<_ProductList> createState() => _ProductListState();
}

class _ProductListState extends State<_ProductList> {
  static const pageSize = 6;

  /// 끝에 닿아 저절로 더 불러오는 것은 여기까지 (그 뒤는 '더 많은 상품 보기')
  static const maxAutoPages = 3;

  bool _showAll = false;
  int _shown = pageSize;
  bool _loadingMore = false;

  @override
  void didUpdateWidget(_ProductList old) {
    super.didUpdateWidget(old);
    // 다시 진단하면 처음 선택도 새 설문으로 (분류는 BrowseProvider.syncTo가 맞춘다)
    if (old.profile.type != widget.profile.type ||
        old.profile.emergency != widget.profile.emergency) {
      _showAll = false;
      _shown = pageSize;
    }
  }

  void _resetPaging() {
    _shown = pageSize;
    _loadingMore = false;
  }

  BrowseProvider get _browse => context.read<BrowseProvider>();

  void _toggle(ProductFilter f) {
    final filters = _browse.filters;
    setState(() {
      if (_showAll) {
        // 전체보기에서 하나를 누르면 그것만 본다
        _showAll = false;
        _browse.setFilters({f});
      } else if (filters.contains(f)) {
        _browse.setFilters({...filters}..remove(f));
      } else {
        _browse.setFilters({...filters, f});
      }
      _resetPaging();
    });
  }

  void _toggleAll() {
    setState(() {
      _showAll = !_showAll;
      if (!_showAll) _browse.reset(widget.profile);
      _resetPaging();
    });
  }

  Future<void> _pickSort() async {
    final picked = await showSortSheet(context, _browse.sort);
    if (picked == null || !mounted) return;
    setState(() {
      _browse.setSort(picked);
      _resetPaging();
    });
  }

  Future<void> _loadMore() async {
    if (_loadingMore) return;
    setState(() => _loadingMore = true);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() {
      _shown += pageSize;
      _loadingMore = false;
    });
  }

  String _filterLabel(BuildContext context) {
    if (_showAll) return say(context, '전체보기', '모두');
    final easy = EasyMode.of(context);
    return [
      for (final f in ProductFilter.values)
        if (context.read<BrowseProvider>().filters.contains(f)) easy ? f.easyLabel : f.label,
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final easy = EasyMode.of(context);
    final browse = context.watch<BrowseProvider>()..syncTo(profile);
    final filters = browse.filters;
    final list =
        Browse.list(widget.all, profile, filters, showAll: _showAll, sort: browse.sort);
    final visible = list.take(_shown).toList();
    final pagesShown = (_shown / pageSize).ceil();
    // 순위(금리 상승 보너스 포함)와 상관없이 세후 금리가 가장 높은 상품에만 '가장 유리해요'
    final best = Recommender.bestSaving(
      list.where((p) => !Recommender.aboveProfile(p, profile)).toList(),
      profile,
    );

    Widget sectionTitle(String section) => switch (section) {
          'parking' => _SectionTitle(
              title: say(context, '비상금은 파킹통장에', '급할 때 쓸 돈은 여기에'),
              caption: say(context, '언제든 꺼낼 수 있어요', '언제든 바로 꺼내요'),
            ),
          'saving' => _SectionTitle(
              title: '안전하게 모으기',
              caption: say(context, '원금이 보장돼요', '넣은 돈이 줄지 않아요'),
            ),
          'invest' => _SectionTitle(
              title: say(context, '조금 더 불리기', '조금 더 늘려 보기'),
              caption: say(context, '원금을 잃을 수 있어요', '넣은 돈보다 줄 수 있어요'),
            ),
          _ => _SectionTitle(
              title: say(context, '내 성향보다 위험한 상품', '내 답보다 위험한 곳'),
              caption: say(context, '추천하지 않아요', '권하지 않아요'),
            ),
        };

    final items = <Widget>[];
    String? lastSection;
    for (var i = 0; i < visible.length; i++) {
      final p = visible[i];
      final section = Browse.section(p, profile);
      if (section != lastSection) {
        if (lastSection != null) items.add(const SizedBox(height: 16));
        items.add(sectionTitle(section));
        lastSection = section;
      }
      final isBest = identical(p, best);
      items.add(Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: FadeSlideIn(
          // 새로 붙은 묶음만 차례로 떠오르게
          delay: Duration(milliseconds: 50 * (i % pageSize)),
          child: ProductCard(
            product: p,
            profile: profile,
            best: isBest,
            onTap: () => openProduct(context, p, profile: profile, best: isBest),
          ),
        ),
      ));
    }

    final Widget end;
    if (list.isEmpty) {
      end = Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Text(
          keepWords(say(context, '고른 분류에 맞는 상품이 없어요. 위에서 분류를 골라 주세요',
              '고른 것에 맞는 곳이 없어요. 위에서 골라 주세요')),
          style: AppText.body,
          textAlign: TextAlign.center,
        ),
      );
    } else if (_shown < list.length && pagesShown < maxAutoPages) {
      // 끝에 닿으면(이 줄이 그려지면) 더 불러온다
      end = _LoadMoreRow(key: ValueKey('more-$_shown'), onShown: _loadMore);
    } else if (_shown < list.length) {
      end = Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        child: AppButton(
          label: say(context, '더 많은 상품 보기 (${list.length - _shown}개 더)',
              '더 보기 (${list.length - _shown}개 더)'),
          tone: ButtonTone.neutral,
          height: 52,
          onPressed: () => Navigator.of(context).push(fadeRoute<void>(AllProductsScreen(
            products: list,
            profile: profile,
            filterLabel: _filterLabel(context),
            best: best,
          ))),
        ),
      );
    } else {
      end = Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          say(context, '모두 봤어요 · ${list.length}개', '다 봤어요 · ${list.length}개'),
          style: AppText.caption,
          textAlign: TextAlign.center,
        ),
      );
    }

    final parking = list.where((p) => p.kind == ProductKind.parking);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${profile.type.label} 맞춤 추천',
                style: AppText.caption.copyWith(fontSize: 14),
              ),
            ),
            IconButton(
              tooltip: '상품 검색',
              icon: const Icon(Icons.search, color: AppColors.text),
              onPressed: () => Navigator.of(context).push(fadeRoute<void>(const SearchScreen())),
            ),
            const EasyToggleButton(),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          say(context, '지금 가입하기 좋은\n상품이에요', '지금 들기 좋은\n곳을 골랐어요'),
          style: AppText.title,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.schedule, size: 14, color: AppColors.textMuted),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                '${dotDate(widget.asOf)} 기준${widget.isSample ? ' · 예시 금리' : ''}',
                style: AppText.caption,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        FadeSlideIn(child: MoneyStepsCard(profile: profile)),
        const SizedBox(height: 20),
        // 분류: 처음 선택은 설문으로 (Browse.defaults)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final f in ProductFilter.values)
              _FilterChip(
                label: easy ? f.easyLabel : f.label,
                selected: _showAll || filters.contains(f),
                onTap: () => _toggle(f),
              ),
            _FilterChip(
              label: say(context, '전체보기', '모두 보기'),
              selected: _showAll,
              onTap: _toggleAll,
            ),
          ],
        ),
        if (_showAll) ...[
          const SizedBox(height: 8),
          Text(
            keepWords(say(context, '내 성향보다 위험한 상품도 함께 보여 드려요. 이런 상품은 추천하지 않아요',
                '내 답보다 위험한 곳도 같이 보여요. 권하지는 않아요')),
            style: AppText.caption.copyWith(color: AppColors.warn),
          ),
        ],
        const SizedBox(height: 12),
        // 몇 개인지와 순서 바꾸기를 한 줄에
        Row(
          children: [
            Expanded(
              child: Text(
                say(context, '상품 ${list.length}개', '${list.length}곳'),
                style: AppText.caption,
              ),
            ),
            _SortButton(sort: browse.sort, onTap: _pickSort),
          ],
        ),
        const SizedBox(height: 8),
        ...items,
        end,
        const SizedBox(height: 12),
        Text(
          widget.isSample
              ? '예시 데이터예요. 금융감독원 자료를 연결하면 실제 금리로 바뀌어요.\n정보 제공 목적이며 투자 권유가 아니에요.'
              : '자료: ${widget.source.isEmpty ? '금융감독원 금융상품통합비교공시' : widget.source}, ${dotDate(widget.asOf)} 기준.\n'
                  '예금·적금 금리는 우대 조건을 모두 채웠을 때의 최고 금리예요. ${parking.any((p) => p.isExample) ? '파킹통장과 ' : ''}투자 상품은 예시예요.\n'
                  '${parking.isNotEmpty && !parking.any((p) => p.isExample) ? '파킹통장: 은행연합회 입출금자유예금 비교공시.\n' : ''}'
                  '정보 제공 목적이며 투자 권유가 아니에요.',
          style: AppText.caption,
        ),
      ],
    );
  }
}

/// 분류 버튼. 고르면 테두리·배경·굵은 글씨로 표시한다.
/// 체크 아이콘을 붙이거나 굵기만 바꾸면 버튼이 넓어져 한 줄이 두 줄로 넘어가므로,
/// 굵은 글씨 너비를 미리 잡아 두어 고르기 전후 크기가 같다.
class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// 굵은 글씨일 때의 너비. 고르기 전에도 이만큼 자리를 잡는다.
  static double _width(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width.ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    final style = AppText.label.copyWith(fontSize: 15);
    final bold = style.copyWith(fontWeight: FontWeight.w700);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.accentSoft : AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? AppColors.accent : AppColors.lineStrong,
            width: 1.5,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: _width(context, label, bold)),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: selected
                    ? bold.copyWith(color: AppColors.accent)
                    : style.copyWith(
                        color: AppColors.textSub,
                        fontWeight: FontWeight.w500,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// '추천순 ▾' 처럼 지금 순서를 보여 주고, 누르면 순서를 고르는 창을 연다.
class _SortButton extends StatelessWidget {
  const _SortButton({required this.sort, required this.onTap});

  final ProductSort sort;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final easy = EasyMode.of(context);
    return Semantics(
      button: true,
      label: '순서: ${sort.label}, 바꾸기',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.swap_vert, size: 16, color: AppColors.textSub),
              const SizedBox(width: 4),
              Text(
                easy ? sort.easyLabel : sort.label,
                style: AppText.caption.copyWith(
                  color: AppColors.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 순서 고르기 창. 고른 순서를 돌려준다 (닫으면 null).
Future<ProductSort?> showSortSheet(BuildContext context, ProductSort current) {
  return showModalBottomSheet<ProductSort>(
    context: context,
    builder: (context) {
      final easy = EasyMode.of(context);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Text(say(context, '순서', '어떤 순서로 볼까요'), style: AppText.heading),
              ),
              for (final s in ProductSort.values)
                ListTile(
                  title: Text(
                    easy ? s.easyLabel : s.label,
                    style: AppText.label.copyWith(
                      color: s == current ? AppColors.accent : AppColors.text,
                      fontWeight: s == current ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  trailing: s == current
                      ? const Icon(Icons.check, color: AppColors.accent)
                      : null,
                  selected: s == current,
                  onTap: () => Navigator.of(context).pop(s),
                ),
            ],
          ),
        ),
      );
    },
  );
}

/// 목록 끝의 '불러오는 중'. 이 줄이 그려지면(끝에 닿으면) onShown으로 더 불러온다.
class _LoadMoreRow extends StatefulWidget {
  const _LoadMoreRow({super.key, required this.onShown});

  final VoidCallback onShown;

  @override
  State<_LoadMoreRow> createState() => _LoadMoreRowState();
}

class _LoadMoreRowState extends State<_LoadMoreRow> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onShown();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: '상품을 더 불러오고 있어요',
      child: const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.accent),
            ),
            SizedBox(width: 10),
            Text('상품을 더 불러오고 있어요', style: AppText.caption),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.caption});

  final String title;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      // 큰 글씨에서 옆자리가 모자라면 설명이 다음 줄로 내려간다 (한 글자씩 꺾이지 않게)
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 8,
        runSpacing: 2,
        children: [
          Text(keepWords(title), style: AppText.heading),
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Text(keepWords(caption), style: AppText.caption),
          ),
        ],
      ),
    );
  }
}

/// 로딩 중에는 실제 카드 자리만큼 회색 자리를 보여 준다 (반짝이는 효과는 쓰지 않음).
class _LoadingView extends StatelessWidget {
  const _LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    Widget block(double width, double height) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: AppColors.fill,
            borderRadius: BorderRadius.circular(8),
          ),
        );
    return Semantics(
      label: '상품을 불러오고 있어요',
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          block(120, 16),
          const SizedBox(height: 10),
          block(220, 28),
          const SizedBox(height: 8),
          block(160, 28),
          const SizedBox(height: 28),
          for (var i = 0; i < 4; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    block(100, 12),
                    const SizedBox(height: 10),
                    block(180, 18),
                    const SizedBox(height: 12),
                    block(130, 22),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColors.textMuted),
            const SizedBox(height: 16),
            Text(title, style: AppText.heading, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(message, style: AppText.body, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            SizedBox(
              width: 200,
              child: AppButton(
                label: actionLabel,
                tone: ButtonTone.neutral,
                height: 48,
                onPressed: onAction,
              ),
            ),
            if (secondaryLabel != null) ...[
              const SizedBox(height: 4),
              TextButton(onPressed: onSecondary, child: Text(secondaryLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
