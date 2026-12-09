import 'package:flutter/material.dart';

import '../app/easy.dart';
import '../app/theme.dart';
import '../logic/recommender.dart';
import '../models/product.dart';
import '../models/profile.dart';
import 'buttons.dart';
import 'common.dart';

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
        Text(
          rateText,
          style: AppText.figureSmall.copyWith(
            fontSize: 20,
            color: saving ? AppColors.accent : AppColors.text,
          ),
        ),
        if (!saving) ...[
          const SizedBox(height: 4),
          Text(
            easy ? '넣은 돈보다 줄어들 수 있어요' : '원금을 잃을 수 있어요',
            style: AppText.caption.copyWith(color: AppColors.warn),
          ),
        ],
      ],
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
    return PressScale(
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
    );
  }
}
