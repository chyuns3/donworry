import 'package:flutter/material.dart';

import '../app/easy.dart';
import '../app/format.dart';
import '../app/theme.dart';
import '../logic/recommender.dart';
import '../models/product.dart';
import '../models/profile.dart';
import '../models/risk.dart';
import 'buttons.dart';
import 'common.dart';
import 'provider_logo.dart';

String heroTag(Product p) => 'product-${p.id}';

/// 목록 카드와 상세 화면 맨 위에서 똑같이 쓰는 머리 부분. Hero로 이어진다.
class ProductHeadline extends StatelessWidget {
  const ProductHeadline({
    super.key,
    required this.product,
    required this.profile,
    this.best = false,
  });

  final Product product;
  final Profile? profile;
  final bool best;

  @override
  Widget build(BuildContext context) {
    final saving = product.kind.isSaving;
    final easy = EasyMode.of(context);
    final rateText = Recommender.rateText(product, profile, easy: easy);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (best) ...[
          Tag(easy ? '이자를 가장 많이 줘요' : '가장 유리해요'),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            ProviderLogo(product: product),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${product.provider} · ${easy ? product.kind.easyLabel : product.kind.label}',
                style: AppText.caption,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            RiskBadge(product.risk),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          product.name,
          style: AppText.label.copyWith(
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        if (saving)
          _SavingRate(product: product, profile: profile)
        else
          Text(
            rateText,
            style: AppText.figureSmall.copyWith(fontSize: 20, color: AppColors.text),
          ),
        if (!saving) ...[
          const SizedBox(height: 4),
          Text(
            easy ? '넣은 돈보다 줄어들 수 있어요' : '원금을 잃을 수 있어요',
            style: AppText.caption.copyWith(color: AppColors.warn),
          ),
        ],
        const SizedBox(height: 12),
        ProductBadges(product: product, profile: profile),
      ],
    );
  }
}

/// 예금·적금 금리: 큰 글씨로 최대 금리, 그 아래 '기본 n%' '우대 +n%p', 세금 뗀 금리.
/// 우대 조건을 다 채우기 어려운 상품이 많아서 기본 금리를 함께 보여 준다.
class _SavingRate extends StatelessWidget {
  const _SavingRate({required this.product, required this.profile});

  final Product product;
  final Profile? profile;

  @override
  Widget build(BuildContext context) {
    final easy = EasyMode.of(context);
    final p = product;
    final hasBonus = p.bonusRate > 0;
    final head = hasBonus
        ? (easy ? '1년에 최대 ${pct(p.rate)}%' : '최대 연 ${pct(p.rate)}%')
        : (easy ? '1년에 ${pct(p.rate)}%' : '연 ${pct(p.rate)}%');
    Widget chip(String text, {bool strong = false}) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: strong ? AppColors.accentSoft : AppColors.fill,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            text,
            style: AppText.caption.copyWith(
              color: strong ? AppColors.accent : AppColors.textSub,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          head,
          style: AppText.figureSmall.copyWith(fontSize: 20, color: AppColors.accent),
        ),
        if (hasBonus) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              chip(easy ? '조건 없이 ${pct(p.baseRate!)}%' : '기본 ${pct(p.baseRate!)}%'),
              chip(
                easy ? '조건 채우면 +${pct(p.bonusRate)}%' : '우대 +${pct(p.bonusRate)}%p',
                strong: true,
              ),
            ],
          ),
        ],
        const SizedBox(height: 6),
        Text(
          keepWords(Recommender.taxText(p, profile, easy: easy)),
          style: AppText.caption,
        ),
        if (Recommender.highRateShort(p, easy: easy) case final why?) ...[
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(Icons.info_outline, size: 14, color: AppColors.textSub),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  keepWords(why),
                  style: AppText.caption.copyWith(color: AppColors.textSub),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// 상품마다 꼭 알아야 할 것: 예금자보호, 나이 조건, 비과세, 한 달 한도
class ProductBadges extends StatelessWidget {
  const ProductBadges({
    super.key,
    required this.product,
    required this.profile,
  });

  final Product product;
  final Profile? profile;

  @override
  Widget build(BuildContext context) {
    final easy = EasyMode.of(context);
    final p = product;
    final badges = <_Badge>[
      if (p.depositProtected)
        _Badge(
          Icons.shield_outlined,
          easy ? '은행이 망해도 1억 원까지 돌려받아요' : '예금자보호 1억 원',
          _BadgeTone.good,
        )
      else
        _Badge(
          Icons.remove_moderator_outlined,
          easy ? '은행처럼 지켜 주지 않아요' : '예금자보호 안 돼요',
          _BadgeTone.warn,
        ),
      if (p.maxAge != null)
        _Badge(Icons.cake_outlined, '만 ${p.maxAge}세까지 가입', _BadgeTone.plain),
      if (p.minAge != null)
        _Badge(Icons.cake_outlined, '만 ${p.minAge}세부터 가입', _BadgeTone.plain),
      if (p.firstCustomerOnly)
        _Badge(Icons.person_add_alt_1_outlined,
            easy ? '이 은행 처음인 사람만' : '첫 거래 고객만', _BadgeTone.plain)
      else if (p.firstCustomerBonus)
        _Badge(Icons.person_add_alt_1_outlined,
            easy ? '처음이면 이자 더 줘요' : '첫 거래면 우대', _BadgeTone.plain),
      if (p.onePerPerson)
        _Badge(Icons.looks_one_outlined, easy ? '한 사람에 하나만' : '1인 1계좌', _BadgeTone.plain),
      if (p.saleLimits.isNotEmpty)
        _Badge(Icons.timer_outlined, easy ? '정해진 때·수만 팔아요' : '판매 기간·수량 한정',
            _BadgeTone.plain),
      if (Recommender.isTaxFree(p, profile))
        _Badge(
          Icons.receipt_long_outlined,
          easy ? '이자에 세금 안 내요' : '비과세',
          _BadgeTone.good,
        ),
      if (p.rateUpTo != null)
        _Badge(Icons.account_balance_wallet_outlined, '${manWon(p.rateUpTo!)}까지 이 금리',
            _BadgeTone.plain),
      if (p.isExample)
        _Badge(Icons.edit_note, easy ? '연습용 예시예요' : '예시 상품', _BadgeTone.warn),
      if (p.maxMonthly != null)
        _Badge(
          Icons.calendar_month_outlined,
          '한 달 ${manWon(p.maxMonthly!)}까지',
          _BadgeTone.plain,
        ),
    ];
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [for (final b in badges) _BadgeChip(badge: b)],
    );
  }
}

enum _BadgeTone { good, warn, plain }

class _Badge {
  const _Badge(this.icon, this.text, this.tone);

  final IconData icon;
  final String text;
  final _BadgeTone tone;
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({required this.badge});

  final _Badge badge;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (badge.tone) {
      _BadgeTone.good => (AppColors.accent, AppColors.accentSoft),
      _BadgeTone.warn => (AppColors.warn, AppColors.warnSoft),
      _BadgeTone.plain => (AppColors.textSub, AppColors.fill),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(badge.icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              badge.text,
              style: AppText.caption.copyWith(
                color: fg,
                fontWeight: FontWeight.w500,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.profile,
    required this.onTap,
    this.best = false,
  });

  final Product product;
  final Profile profile;
  final VoidCallback onTap;
  final bool best;

  @override
  Widget build(BuildContext context) {
    final easy = EasyMode.of(context);
    final p = product;
    // 카드 하나를 한 번에 읽는다: 이름, 금리, 위험, 보호 여부
    final label = [
      if (best) easy ? '이자를 가장 많이 줘요' : '가장 유리해요',
      p.name,
      '${p.provider} ${easy ? p.kind.easyLabel : p.kind.label}',
      Recommender.rateText(p, profile, easy: easy),
      if (p.kind.isSaving) Recommender.taxText(p, profile, easy: easy),
      ?Recommender.highRateShort(p, easy: easy),
      riskLabel(p.risk, easy: easy),
      if (!p.depositProtected) easy ? '넣은 돈보다 줄어들 수 있어요' : '원금 손실 가능',
      if (p.depositProtected) '예금자보호 1억 원',
    ].join(', ');
    return Semantics(
      button: true,
      label: label,
      hint: '자세히 보기',
      excludeSemantics: true,
      child: PressScale(
        child: Hero(
          tag: heroTag(product),
          child: Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: ProductHeadline(
                  product: product,
                  profile: profile,
                  best: best,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
