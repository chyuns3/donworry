import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../models/product.dart';

/// 금융회사 로고. 로고 그림이 없으면 회사 이름 첫 글자, 투자 예시 상품은 종류 아이콘.
/// 로고는 npm run data가 assets/logos/에 받아 둔 것 (앱이 실행 중에 은행 사이트를 부르지 않는다).
class ProviderLogo extends StatelessWidget {
  const ProviderLogo({super.key, required this.product, this.size = 28});

  final Product product;
  final double size;

  static String initial(String provider) {
    final name = provider.replaceAll('주식회사', '').trim();
    return name.isEmpty ? '?' : name.characters.first;
  }

  @override
  Widget build(BuildContext context) {
    final code = product.providerCode;
    final Widget inner;
    if (code != null) {
      inner = Image.asset(
        'assets/logos/$code.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => _letter(),
      );
    } else if (product.kind.isSaving) {
      inner = _letter();
    } else {
      inner = Icon(_kindIcon(product.kind),
          size: size * 0.6, color: AppColors.textSub);
    }
    // 로고는 장식이라 화면 읽기에서는 옆의 회사 이름만 읽는다.
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.fill),
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
        child: inner,
      ),
    );
  }

  Widget _letter() => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        color: AppColors.accentSoft,
        child: Text(
          initial(product.provider),
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontSize: size * 0.48,
            fontWeight: FontWeight.w700,
            color: AppColors.accent,
            height: 1,
          ),
        ),
      );

  static IconData _kindIcon(ProductKind kind) => switch (kind) {
        ProductKind.bond => Icons.account_balance_outlined,
        ProductKind.etf => Icons.pie_chart_outline,
        ProductKind.stock => Icons.show_chart,
        ProductKind.crypto => Icons.currency_bitcoin,
        _ => Icons.savings_outlined,
      };
}
