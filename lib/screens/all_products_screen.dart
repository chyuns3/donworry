import 'package:flutter/material.dart';

import '../app/easy.dart';
import '../app/theme.dart';
import '../models/product.dart';
import '../models/profile.dart';
import '../widgets/product_card.dart';
import 'open_product.dart';

/// 추천 목록에서 '더 많은 상품 보기'를 누르면 고른 분류의 상품을 한 번에 모두 보여 준다.
/// Stateless: 보여 줄 목록을 받아서 그리기만 해서
class AllProductsScreen extends StatelessWidget {
  const AllProductsScreen({
    super.key,
    required this.products,
    required this.profile,
    required this.filterLabel,
    this.best,
  });

  final List<Product> products;
  final Profile profile;

  /// 고른 분류 (예: '예금 · 적금')
  final String filterLabel;

  /// '가장 유리해요'를 붙일 상품
  final Product? best;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(say(context, '상품 모두 보기', '모두 보기'), style: AppText.heading),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        itemCount: products.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text('$filterLabel · ${products.length}개', style: AppText.caption),
            );
          }
          final p = products[i - 1];
          final isBest = identical(p, best);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ProductCard(
              product: p,
              profile: profile,
              best: isBest,
              onTap: () => openProduct(context, p, profile: profile, best: isBest),
            ),
          );
        },
      ),
    );
  }
}
