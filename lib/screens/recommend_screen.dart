import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/easy.dart';
import '../app/format.dart';
import '../app/motion.dart';
import '../app/theme.dart';
import '../logic/recommender.dart';
import '../models/product.dart';
import '../models/profile.dart';
import '../viewmodels/product_provider.dart';
import '../viewmodels/profile_provider.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import '../widgets/easy_toggle.dart';
import '../widgets/money_steps_card.dart';
import '../widgets/product_card.dart';
import '../widgets/risk_confirm_sheet.dart';
import 'product_detail_screen.dart';
import 'survey_screen.dart';

/// 추천 상품 목록. FutureBuilder로 로딩·오류·빈·데이터 4상태를 보여 준다.
/// Stateless: 바뀌는 값(상품·진단)은 모두 Provider에 있고, 이 화면은 읽어서 그리기만 해서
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
                    products: list,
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

class _ProductList extends StatelessWidget {
  const _ProductList({
    super.key,
    required this.products,
    required this.profile,
    required this.asOf,
    required this.isSample,
    required this.source,
  });

  final List<Product> products;
  final Profile profile;
  final DateTime asOf;
  final bool isSample;
  final String source;

  Future<void> _open(BuildContext context, Product product, bool best) async {
    if (product.risk >= 4) {
      final ok = await confirmHighRisk(context);
      if (!ok || !context.mounted) return;
    }
    Navigator.of(context).push(
      fadeRoute<void>(ProductDetailScreen(product: product, best: best)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final parking = products.where((p) => p.kind == ProductKind.parking).toList();
    final savings = products
        .where((p) => p.kind.isSaving && p.kind != ProductKind.parking)
        .toList();
    final invests = products.where((p) => !p.kind.isSaving).toList();
    var order = 0;

    Widget card(Product p, {bool best = false}) {
      final delay = Duration(milliseconds: 50 * order++);
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: FadeSlideIn(
          delay: delay,
          child: ProductCard(
            product: p,
            profile: profile,
            best: best,
            onTap: () => _open(context, p, best),
          ),
        ),
      );
    }

    // 순위(금리 상승 보너스 포함)와 상관없이 세후 금리가 가장 높은 상품에만 '가장 유리해요'
    final best = Recommender.bestSaving(products, profile);
    final rest = products.where((p) => p.kind != ProductKind.parking);
    final savingsFirst = rest.isEmpty || rest.first.kind.isSaving;

    List<Widget> savingsSection() => [
          if (savings.isNotEmpty) ...[
            _SectionTitle(
              title: '안전하게 모으기',
              caption: say(context, '원금이 보장돼요', '넣은 돈이 줄지 않아요'),
            ),
            for (final p in savings) card(p, best: identical(p, best)),
          ],
        ];

    List<Widget> investSection() => [
          if (invests.isNotEmpty) ...[
            _SectionTitle(
              title: say(context, '조금 더 불리기', '조금 더 늘려 보기'),
              caption: say(context, '원금을 잃을 수 있어요', '넣은 돈보다 줄 수 있어요'),
            ),
            for (final p in invests) card(p),
          ],
        ];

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
                '${dotDate(asOf)} 기준${isSample ? ' · 예시 금리' : ''}'
                ' · ${say(context, '추천 비율이 큰 것부터', '나에게 맞는 것부터')}',
                style: AppText.caption,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        FadeSlideIn(child: MoneyStepsCard(profile: profile)),
        const SizedBox(height: 28),
        // 비상금이 아직 없으면 파킹통장을 맨 위에 (돈 모으는 순서 1단계)
        if (parking.isNotEmpty) ...[
          _SectionTitle(
            title: say(context, '비상금은 파킹통장에', '급할 때 쓸 돈은 여기에'),
            caption: say(context, '언제든 꺼낼 수 있어요', '언제든 바로 꺼내요'),
          ),
          for (final p in parking) card(p),
          const SizedBox(height: 16),
        ],
        // 성향의 추천 비율이 큰 쪽 묶음을 먼저 (Recommender.recommend 순서를 따른다)
        if (savingsFirst) ...[
          ...savingsSection(),
          if (invests.isNotEmpty) const SizedBox(height: 16),
          ...investSection(),
        ] else ...[
          ...investSection(),
          if (savings.isNotEmpty) const SizedBox(height: 16),
          ...savingsSection(),
        ],
        const SizedBox(height: 12),
        Text(
          isSample
              ? '예시 데이터예요. 금융감독원 자료를 연결하면 실제 금리로 바뀌어요.\n정보 제공 목적이며 투자 권유가 아니에요.'
              : '자료: ${source.isEmpty ? '금융감독원 금융상품통합비교공시' : source}, ${dotDate(asOf)} 기준.\n'
                  '예금·적금 금리는 우대 조건을 모두 채웠을 때의 최고 금리예요. ${parking.any((p) => p.isExample) ? '파킹통장과 ' : ''}투자 상품은 예시예요.\n'
                  '${parking.isNotEmpty && !parking.any((p) => p.isExample) ? '파킹통장: 은행연합회 입출금자유예금 비교공시.\n' : ''}'
                  '정보 제공 목적이며 투자 권유가 아니에요.',
          style: AppText.caption,
        ),
      ],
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(title, style: AppText.heading),
          const SizedBox(width: 8),
          Flexible(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(caption, style: AppText.caption),
            ),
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
