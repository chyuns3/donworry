import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../models/product.dart';

/// 금융회사 원형 심볼 로고.
/// - 로고 그림이 있으면 그 그림 (npm run data가 assets/logos/에 받아 둔 것)
/// - 없으면(새로 생긴 은행 등) 회사 대표 색 바탕에 이름 첫 글자
/// - 투자 예시 상품은 종류 아이콘 (위험 등급 색)
/// 앱이 실행 중에 은행 사이트를 부르지 않는다.
class ProviderLogo extends StatelessWidget {
  const ProviderLogo({super.key, required this.product, this.size = 28});

  final Product product;
  final double size;

  static String initial(String provider) {
    final name = provider.replaceAll('주식회사', '').trim();
    return name.isEmpty ? '?' : name.characters.first;
  }

  /// '#RRGGBB' → Color. 잘못된 값이면 null.
  static Color? parseColor(String? hex) {
    if (hex == null || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(hex)) return null;
    return Color(int.parse(hex.substring(1), radix: 16) | 0xFF000000);
  }

  @override
  Widget build(BuildContext context) {
    final code = product.providerCode;
    final Widget inner;
    if (code != null) {
      // 원형 심볼은 원을 꽉 채우고, 세로로 긴 심볼(SC제일은행 등)은 흰 바탕 가운데에
      inner = ColoredBox(
        color: Colors.white,
        child: Image.asset(
          'assets/logos/$code.png',
          width: size,
          height: size,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => _letter(),
        ),
      );
    } else if (product.kind.isSaving) {
      inner = _letter();
    } else {
      final color = AppColors.risk(product.risk);
      inner = ColoredBox(
        color: color.withValues(alpha: 0.12),
        child: Center(
          child: Icon(_kindIcon(product.kind), size: size * 0.6, color: color),
        ),
      );
    }
    // 로고는 장식이라 화면 읽기에서는 옆의 회사 이름만 읽는다.
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: ClipOval(child: inner),
      ),
    );
  }

  Widget _letter() {
    final background = parseColor(product.providerColor) ?? AppColors.accent;
    // 노란색처럼 밝은 바탕이면 글자를 어둡게
    final dark = background.computeLuminance() > 0.5;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: background,
      child: Text(
        initial(product.provider),
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: size * 0.48,
          fontWeight: FontWeight.w700,
          color: dark ? AppColors.text : Colors.white,
          height: 1,
        ),
      ),
    );
  }

  static IconData _kindIcon(ProductKind kind) => switch (kind) {
        ProductKind.bond => Icons.account_balance_outlined,
        ProductKind.etf => Icons.pie_chart_outline,
        ProductKind.stock => Icons.show_chart,
        ProductKind.crypto => Icons.currency_bitcoin,
        _ => Icons.savings_outlined,
      };
}
