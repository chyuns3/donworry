import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app/easy.dart';
import '../app/motion.dart';
import '../app/theme.dart';
import '../logic/rate_change.dart';
import '../logic/recommender.dart';
import '../models/product.dart';
import '../viewmodels/favorite_provider.dart';
import '../viewmodels/profile_provider.dart';
import '../viewmodels/browse_provider.dart';
import '../viewmodels/search_provider.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import 'product_detail_screen.dart';
import 'share_screen.dart';
import 'start_screen.dart';
import 'survey_screen.dart';

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.caption,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String caption;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.label),
                const SizedBox(height: 2),
                AnimatedSwitcher(
                  duration: Motion.of(context, Motion.base),
                  child: Text(
                    caption,
                    key: ValueKey(caption),
                    style: AppText.caption,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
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
    );
  }
}

/// Stateful: 관심 상품을 넣고 뺄 때 목록이 움직이도록 화면에 보이는 목록(AnimatedList)을 따로 들고 있어서 (원본은 FavoriteProvider)
class MyInfoScreen extends StatefulWidget {
  const MyInfoScreen({super.key});

  @override
  State<MyInfoScreen> createState() => _MyInfoScreenState();
}

class _MyInfoScreenState extends State<MyInfoScreen> {
  final _listKey = GlobalKey<AnimatedListState>();
  late final FavoriteProvider _favorites;
  late List<Product> _items;

  @override
  void initState() {
    super.initState();
    _favorites = context.read<FavoriteProvider>();
    _items = List.of(_favorites.items);
    _favorites.addListener(_sync);
  }

  @override
  void dispose() {
    _favorites.removeListener(_sync);
    super.dispose();
  }

  /// 다른 화면에서 담거나 뺀 관심 상품을 목록 움직임과 함께 맞춘다.
  void _sync() {
    final next = _favorites.items;
    final duration = Motion.of(context, Motion.base);
    for (var i = _items.length - 1; i >= 0; i--) {
      if (!next.contains(_items[i])) {
        final removed = _items.removeAt(i);
        _listKey.currentState?.removeItem(
          i,
          (context, animation) => _buildRow(removed, animation),
          duration: duration,
        );
      }
    }
    for (var i = 0; i < next.length; i++) {
      if (!_items.contains(next[i])) {
        _items.insert(i, next[i]);
        _listKey.currentState?.insertItem(i, duration: duration);
      }
    }
    setState(() {});
  }

  /// 지우기 전에 한 번 묻는다. 두 버튼은 같은 크기·같은 무게.
  Future<void> _confirmReset() async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('처음부터 다시 할까요?', style: AppText.heading),
              const SizedBox(height: 8),
              const Text(
                '진단 결과, 관심 상품, 글씨·쉬운 말 설정을 이 휴대폰에서 지워요.',
                style: AppText.body,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: '그대로 두기',
                      tone: ButtonTone.neutral,
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppButton(
                      label: '지우고 다시 하기',
                      tone: ButtonTone.danger,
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
    if (ok != true || !mounted) return;
    final profile = context.read<ProfileProvider>();
    context.read<SearchProvider>().clear();
    context.read<BrowseProvider>().clear();
    _favorites.clear();
    await _favorites.store?.writeFavoriteIds(const []);
    await profile.reset();
    if (!mounted) return;
    Navigator.of(context)
        .pushAndRemoveUntil(fadeRoute<void>(const StartScreen()), (_) => false);
  }

  void _remove(Product product) {
    _favorites.remove(product);
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('관심 상품에서 뺐어요'),
          // 되돌리기 버튼이 있어도 몇 초 뒤 사라지게 (아래 버튼을 가리지 않도록)
          persist: false,
          action: SnackBarAction(
            label: '되돌리기',
            onPressed: () => _favorites.toggle(product),
          ),
        ),
      );
  }

  Widget _buildRow(Product product, Animation<double> animation) {
    final profile = context.read<ProfileProvider>().profile;
    final curved = CurvedAnimation(parent: animation, curve: Motion.curve);
    final rate = Recommender.rateText(
      product,
      profile,
      easy: EasyMode.of(context),
    );
    final changeText = rateChangeText(product, easy: EasyMode.of(context));
    final change = lastRateChange(product);
    final rateUp = change != null && change.after.rate > change.before.rate;
    return SizeTransition(
      sizeFactor: curved,
      child: FadeTransition(
        opacity: curved,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.of(context)
                  .push(fadeRoute<void>(ProductDetailScreen(product: product))),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 8, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(product.name, style: AppText.label),
                          const SizedBox(height: 2),
                          Text(
                            '${product.provider} · $rate',
                            style: AppText.caption,
                          ),
                          // 지난번 받은 뒤 금리가 바뀌었으면 알려 준다 (돈워리가 쌓은 기록)
                          if (changeText != null)
                            Row(
                              children: [
                                Icon(
                                  rateUp
                                      ? Icons.arrow_upward_rounded
                                      : Icons.arrow_downward_rounded,
                                  size: 14,
                                  color: AppColors.accent,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    changeText,
                                    style: AppText.caption.copyWith(
                                      color: AppColors.accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      color: AppColors.warn,
                      tooltip: '관심 상품에서 빼기',
                      onPressed: () => _remove(product),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<ProfileProvider>();
    final profile = profileProvider.profile;
    // '처음부터 다시 하기'로 지운 직후, 화면이 바뀌는 동안에는 빈 화면으로 둔다.
    if (profile == null) return const SizedBox.shrink();
    final duration = Motion.of(context, Motion.base);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          const Text('내 정보', style: AppText.title),
          const SizedBox(height: 20),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('나의 투자 성향', style: AppText.caption),
                const SizedBox(height: 4),
                Text(
                  profile.type.label,
                  style: AppText.title.copyWith(
                    fontSize: 22,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  EasyMode.of(context)
                      ? profile.type.easySummary
                      : profile.type.summary,
                  style: AppText.body,
                ),
                const SizedBox(height: 2),
                Text('만 ${profile.age}세 기준', style: AppText.caption),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: '다시 진단하기',
                        tone: ButtonTone.neutral,
                        height: 48,
                        onPressed: () =>
                            Navigator.of(context)
                                .push(fadeRoute<void>(const SurveyScreen())),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppButton(
                        label: '가족에게 보내기',
                        tone: ButtonTone.neutral,
                        height: 48,
                        onPressed: () =>
                            Navigator.of(context)
                                .push(fadeRoute<void>(const ShareScreen())),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const EasyModeCard(),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
            child: Column(
              children: [
                _SwitchRow(
                  title: '글씨 크게 보기',
                  caption: '쉬운 말은 그대로 두고 글씨만 키워요',
                  value: profileProvider.seniorMode,
                  onChanged: profileProvider.setSeniorMode,
                ),
                const Divider(height: 1, color: AppColors.line),
                // 쉬운 취소: 설문에서 동의했더라도 여기서 한 번에 끌 수 있다.
                _SwitchRow(
                  title: '광고·혜택 알림',
                  caption: profileProvider.marketingConsent
                      ? '동의한 상태예요. 끄면 바로 받지 않아요'
                      : '받지 않는 상태예요',
                  value: profileProvider.marketingConsent,
                  onChanged: profileProvider.setMarketingConsent,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            color: AppColors.fill,
            padding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
            child: _SwitchRow(
              title: '다크패턴 예시 켜기 (발표용)',
              caption:
                  '켜면 설문 마지막의 광고 수신 동의가 미리 체크된 채로 나와요. '
                  '실제로 광고를 보내지 않아요',
              value: profileProvider.darkPatternDemo,
              onChanged: profileProvider.setDarkPatternDemo,
            ),
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              const Text('관심 상품', style: AppText.heading),
              const SizedBox(width: 6),
              AnimatedSwitcher(
                duration: duration,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(scale: animation, child: child),
                ),
                child: Text(
                  '${_items.length}',
                  key: ValueKey(_items.length),
                  style: AppText.heading.copyWith(color: AppColors.accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: duration,
            child: _items.isEmpty
                ? const AppCard(
                    key: ValueKey('empty'),
                    child: Text(
                      '아직 담은 상품이 없어요.\n상품 상세에서 관심 상품에 담을 수 있어요',
                      style: AppText.body,
                    ),
                  )
                : const SizedBox.shrink(key: ValueKey('list')),
          ),
          AnimatedList(
            key: _listKey,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            initialItemCount: _items.length,
            itemBuilder: (context, index, animation) =>
                _buildRow(_items[index], animation),
          ),
          const SizedBox(height: 24),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _confirmReset,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.warn,
                padding: EdgeInsets.zero,
              ),
              child: const Text('처음부터 다시 하기'),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '진단 결과(나이·설문 답)와 관심 상품은 이 휴대폰과 돈워리 상품 서버에 저장해요. '
            '이름·연락처는 받지 않아요.\n'
            '돈워리는 정보 제공 목적이며 투자 권유가 아니에요.',
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}
