import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app/easy.dart';
import '../app/format.dart';
import '../app/motion.dart';
import '../app/theme.dart';
import '../logic/recommender.dart';
import '../models/product.dart';
import '../models/profile.dart';
import '../viewmodels/favorite_provider.dart';
import '../viewmodels/product_provider.dart';
import '../viewmodels/profile_provider.dart';
import '../widgets/amount_sheet.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';
import '../widgets/rate_history_card.dart';
import 'compare_screen.dart';
import 'glossary_screen.dart';

/// Stateful: 계산기에 넣은 금액이 이 화면 안에서만 바뀌어서 (관심 상품은 FavoriteProvider)
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.product, this.best = false});

  final Product product;
  final bool best;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  // 적금은 한 달 한도가 있으면 그 안에서 (한도 30만 원인데 50만 원으로 계산하지 않게)
  late int _amount = widget.product.kind == ProductKind.savings
      ? (widget.product.maxMonthly ?? 500000).clamp(10000, 500000)
      : 10000000;

  bool get _monthly => widget.product.kind == ProductKind.savings;

  Future<void> _editAmount() async {
    final value = await showAmountSheet(
      context,
      initial: _amount,
      monthly: _monthly,
      max: _monthly ? (widget.product.maxMonthly ?? 50000000) : 50000000,
    );
    if (value != null) setState(() => _amount = value);
  }

  void _toggleFavorite(FavoriteProvider favorites, bool saved) {
    final messenger = ScaffoldMessenger.of(context);
    // 화면은 바로 바뀌고, json-server 쓰기(POST/DELETE /favorites)가 실패하면 알려 준다.
    favorites.toggle(widget.product).then((ok) {
      if (ok) return;
      messenger.showSnackBar(SnackBar(
        content: Text(saved
            ? '서버에서는 빼지 못했어요. 휴대폰에서는 뺐어요'
            : '서버에 저장하지 못했어요. 휴대폰에는 담았어요'),
      ));
    });
    HapticFeedback.mediumImpact();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(saved ? '관심 상품에서 뺐어요' : '관심 상품에 담았어요'),
          // 되돌리기 버튼이 있어도 몇 초 뒤 사라지게 (아래 버튼을 가리지 않도록)
          persist: false,
          action: SnackBarAction(
            label: '되돌리기',
            onPressed: () => favorites.toggle(widget.product),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final profile = context.watch<ProfileProvider>().profile;
    final favorites = context.watch<FavoriteProvider>();
    final saved = favorites.contains(product);

    return Scaffold(
      appBar: AppBar(
        actions: [
          TextButton.icon(
            onPressed: () => startCompare(context, product),
            icon: const Icon(Icons.compare_arrows, size: 20),
            label: Text(say(context, '비교', '견줘 보기')),
            style: TextButton.styleFrom(foregroundColor: AppColors.text),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
                Hero(
                  tag: heroTag(product),
                  flightShuttleBuilder: heroShuttle,
                  child: Material(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: ProductHeadline(
                        product: product,
                        profile: profile,
                        best: widget.best,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (profile != null)
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 120),
                    child: AppCard(
                      color: AppColors.accentSoft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_circle_outline, color: AppColors.accent, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              keepWords(Recommender.reason(
                                product,
                                profile,
                                best: widget.best,
                                easy: EasyMode.of(context),
                              )),
                              style: AppText.body.copyWith(color: AppColors.text),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (Recommender.highRateReasons(product, profile, easy: EasyMode.of(context))
                    case final reasons when reasons.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 140),
                    child: _ReasonsCard(
                      title: Recommender.looksHigh(product)
                          ? say(context, '금리가 높은 이유', '이자가 높은 까닭')
                          : say(context, '이 금리를 받으려면', '이 이자를 받으려면'),
                      reasons: reasons,
                    ),
                  ),
                ],
                if (product.kind == ProductKind.deposit ||
                    product.kind == ProductKind.savings) ...[
                  const SizedBox(height: 12),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 150),
                    child: RateHistoryCard(
                      product: product,
                      profile: profile,
                      isSample: context.read<ProductProvider>().isSample,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 180),
                  child: _Calculator(
                    product: product,
                    profile: profile,
                    amount: _amount,
                    monthly: _monthly,
                    onEdit: _editAmount,
                  ),
                ),
                const SizedBox(height: 12),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 240),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('알아 두세요', style: AppText.heading),
                        const SizedBox(height: 12),
                        for (final line in [product.summary, ...product.conditions])
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 9, right: 10),
                                  child: SizedBox(
                                    width: 4,
                                    height: 4,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: AppColors.textMuted,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(child: Text(keepWords(line), style: AppText.body)),
                              ],
                            ),
                          ),
                        const SizedBox(height: 4),
                        TextButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            fadeRoute<void>(
                              GlossaryScreen(
                                highlight: product.kind.isSaving ? '세후' : '예금자보호',
                              ),
                            ),
                          ),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            foregroundColor: AppColors.accent,
                          ),
                          icon: const Icon(Icons.menu_book_outlined, size: 18),
                          label: const Text('어려운 말 풀이 보기'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  context.read<ProductProvider>().isSample ||
                          !product.kind.isSaving ||
                          product.isExample
                      ? '예시 데이터예요. 정보 제공 목적이며 투자 권유가 아니에요.'
                      : '자료: 금융감독원 금융상품통합비교공시. 우대 조건을 모두 채웠을 때의 최고 금리예요. 정보 제공 목적이며 투자 권유가 아니에요.',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          BottomCta(
            children: [
              AppButton(
                label: saved ? '관심 상품에서 빼기' : '관심 상품에 담기',
                tone: saved ? ButtonTone.danger : ButtonTone.primary,
                onPressed: () => _toggleFavorite(favorites, saved),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 금리가 높은 이유(한도·우대 조건·첫 거래·판매 한정 등). 높은 금리만 보고 고르지 않게.
class _ReasonsCard extends StatelessWidget {
  const _ReasonsCard({required this.title, required this.reasons});

  final String title;
  final List<String> reasons;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline, size: 20, color: AppColors.textSub),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: AppText.heading)),
            ],
          ),
          const SizedBox(height: 12),
          for (final line in reasons)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 9, right: 10),
                    child: SizedBox(
                      width: 4,
                      height: 4,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.textMuted,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                  Expanded(child: Text(keepWords(line), style: AppText.body)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 얼마를 넣으면 얼마를 받는지. 금액을 바꾸면 결과 숫자가 굴러가듯 바뀐다.
class _Calculator extends StatelessWidget {
  const _Calculator({
    required this.product,
    required this.profile,
    required this.amount,
    required this.monthly,
    required this.onEdit,
  });

  final Product product;
  final Profile? profile;
  final int amount;
  final bool monthly;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final interest = Recommender.interest(product, amount, profile);
    final saving = product.kind.isSaving;
    final taxFree = Recommender.isTaxFree(product, profile);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            monthly ? '매달 넣을 돈' : say(context, '넣을 돈', '맡길 돈'),
            style: AppText.caption,
          ),
          const SizedBox(height: 4),
          Semantics(
            button: true,
            label: '금액 바꾸기',
            child: InkWell(
              onTap: onEdit,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        won(amount),
                        style: AppText.figureSmall.copyWith(fontSize: 22),
                      ),
                    ),
                    Text(
                      '바꾸기',
                      style: AppText.caption.copyWith(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.accent, size: 20),
                  ],
                ),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1, color: AppColors.line),
          ),
          if (saving) ...[
            Text(
              product.kind == ProductKind.parking
                  ? say(context, '1년 동안 두면 받는 이자 (금리가 그대로일 때)',
                      '1년 넣어 두면 더 받는 돈 (세금 떼면)')
                  : say(context, '${product.months}개월 뒤 받는 이자',
                      '${product.months}달 뒤 더 받는 돈 (세금 떼면)'),
              style: AppText.caption,
            ),
            const SizedBox(height: 4),
            CountUpText(
              value: interest.net,
              format: (v) => '+${won(v)}',
              style: AppText.figure.copyWith(color: AppColors.accent),
            ),
            const SizedBox(height: 16),
            _Row(label: '넣은 돈', value: won(interest.principal)),
            _Row(
              label: say(context, '세금 떼기 전 이자', '이자 (세금 떼기 전)'),
              value: won(interest.gross),
            ),
            _Row(
              label: '세금',
              value: taxFree
                  ? say(context, '0원 · 비과세', '0원 · 세금 안 내요')
                  : '-${won(interest.tax)} (15.4%)',
              highlight: taxFree,
            ),
            const SizedBox(height: 4),
            _Row(
              label: say(context, '만기에 받는 돈', '끝나는 날 받는 돈'),
              value: won(interest.total),
              strong: true,
            ),
          ] else ...[
            Text(
              say(context, '1년 뒤 예상 수익 (과거 평균 기준)',
                  '1년 뒤 늘어날 수 있는 돈 (지난 평균으로 어림)'),
              style: AppText.caption,
            ),
            const SizedBox(height: 4),
            if (product.rate > 0)
              CountUpText(
                value: interest.gross,
                format: (v) => '+${won(v)}',
                style: AppText.figure,
              )
            else
              Text(
                say(context, '예측하기 어려워요', '알 수 없어요'),
                style: AppText.figure.copyWith(fontSize: 24),
              ),
            const SizedBox(height: 12),
            _Row(
              label: say(context, '나쁜 해에는 (어림)', '안 좋은 해에는 (어림)'),
              value: '-${won((amount * Recommender.badYearDrop(product)).round())}',
              warn: true,
            ),
            Text(
              say(context, '보장되지 않아요. 같은 기간에 손실이 날 수도 있어요',
                  '꼭 이만큼 느는 건 아니에요. 넣은 돈보다 줄어들 수도 있어요'),
              style: AppText.caption.copyWith(color: AppColors.warn, fontSize: 14),
            ),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.value,
    this.strong = false,
    this.highlight = false,
    this.warn = false,
  });

  final String label;
  final String value;
  final bool strong;
  final bool highlight;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: strong ? AppText.label : AppText.body.copyWith(fontSize: 15),
            ),
          ),
          Text(
            value,
            style: AppText.figureSmall.copyWith(
              fontSize: strong ? 17 : 15,
              fontWeight: strong ? FontWeight.w600 : FontWeight.w500,
              color: warn
                  ? AppColors.warn
                  : highlight
                      ? AppColors.accent
                      : AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}
