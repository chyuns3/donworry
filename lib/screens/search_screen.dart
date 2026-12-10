import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/easy.dart';
import '../app/theme.dart';
import '../logic/browse.dart';
import '../models/product.dart';
import '../viewmodels/product_provider.dart';
import '../viewmodels/profile_provider.dart';
import '../viewmodels/search_provider.dart';
import '../widgets/product_card.dart';
import 'open_product.dart';

/// 상품 검색: 은행 이름('카카오'), 상품 종류('적금', '파킹통장', '코인'), 상품 이름으로 찾는다.
/// 검색어가 비어 있으면 최근 검색어를 보여 준다.
/// Stateful: 입력 중인 검색어가 이 화면 안에서만 바뀌어서 (최근 검색어는 SearchProvider)
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();
  final _focus = FocusNode();

  /// 검색어가 비었을 때 눌러 볼 수 있는 예
  static const _examples = ['적금', '예금', '파킹통장', '카카오뱅크', '저축은행'];

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _fill(String word) {
    _query.text = word;
    _query.selection = TextSelection.collapsed(offset: word.length);
    context.read<SearchProvider>().add(word);
  }

  void _open(Product product) {
    context.read<SearchProvider>().add(_query.text);
    _focus.unfocus();
    openProduct(context, product, profile: context.read<ProfileProvider>().profile);
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.text.trim();
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _query,
          focusNode: _focus,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onSubmitted: (w) => context.read<SearchProvider>().add(w),
          style: AppText.body.copyWith(color: AppColors.text, fontSize: 17),
          cursorColor: AppColors.accent,
          decoration: InputDecoration(
            hintText: say(context, '은행, 예금·적금, 상품 이름', '은행 이름이나 상품 이름'),
            hintStyle: AppText.body.copyWith(color: AppColors.textMuted),
            border: InputBorder.none,
          ),
        ),
        actions: [
          if (query.isNotEmpty)
            IconButton(
              tooltip: '검색어 지우기',
              icon: const Icon(Icons.cancel, color: AppColors.textMuted),
              onPressed: _query.clear,
            ),
        ],
      ),
      body: query.isEmpty ? _recent() : _results(query),
    );
  }

  Widget _recent() {
    final search = context.watch<SearchProvider>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Row(
          children: [
            const Expanded(child: Text('최근 검색어', style: AppText.heading)),
            if (search.recent.isNotEmpty)
              TextButton(
                onPressed: search.clear,
                style: TextButton.styleFrom(foregroundColor: AppColors.textSub),
                child: const Text('모두 지우기'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (search.recent.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              say(context, '아직 찾아본 말이 없어요', '아직 찾아본 말이 없어요'),
              style: AppText.body.copyWith(color: AppColors.textMuted),
            ),
          )
        else
          for (final word in search.recent)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => _fill(word),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    const Icon(Icons.history, size: 20, color: AppColors.textMuted),
                    const SizedBox(width: 12),
                    Expanded(child: Text(word, style: AppText.body.copyWith(color: AppColors.text))),
                    IconButton(
                      tooltip: '$word 지우기',
                      icon: const Icon(Icons.close, size: 18, color: AppColors.textMuted),
                      onPressed: () => search.remove(word),
                    ),
                  ],
                ),
              ),
            ),
        const SizedBox(height: 24),
        Text(say(context, '이렇게 찾아보세요', '이렇게 찾아보세요'), style: AppText.heading),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final w in _examples)
              ActionChip(
                label: Text(w),
                onPressed: () => _fill(w),
                backgroundColor: AppColors.fill,
                side: BorderSide.none,
                shape: const StadiumBorder(),
              ),
          ],
        ),
      ],
    );
  }

  Widget _results(String query) {
    final products = context.watch<ProductProvider>();
    final profile = context.watch<ProfileProvider>().profile;
    // 검색은 진단 뒤 화면에서만 연다. 진단을 지운 직후에는 빈 화면.
    if (profile == null) return const SizedBox.shrink();
    return FutureBuilder<List<Product>>(
      future: products.future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator(color: AppColors.accent));
        }
        if (snapshot.hasError) {
          return _Message(
            say(context, '상품을 불러오지 못해서 찾을 수 없어요', '상품을 못 불러와서 찾을 수 없어요'),
          );
        }
        final found = Browse.search(snapshot.data!, query, profile);
        if (found.isEmpty) {
          return _Message(
            say(context, "'$query'에 맞는 상품이 없어요.\n은행 이름이나 '적금', '파킹통장'처럼 찾아보세요",
                "'$query'에 맞는 곳이 없어요.\n은행 이름이나 '적금'처럼 찾아보세요"),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          itemCount: found.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Semantics(
                  liveRegion: true,
                  child: Text('${found.length}개 찾았어요', style: AppText.caption),
                ),
              );
            }
            final p = found[i - 1];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ProductCard(product: p, profile: profile, onTap: () => _open(p)),
            );
          },
        );
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off, size: 40, color: AppColors.textMuted),
            const SizedBox(height: 12),
            Text(keepWords(text), style: AppText.body, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
