import 'package:flutter/material.dart';

import '../app/motion.dart';
import '../logic/recommender.dart';
import '../models/product.dart';
import '../models/profile.dart';
import '../widgets/risk_confirm_sheet.dart';
import 'product_detail_screen.dart';

/// 추천 목록·검색·전체 상품에서 상품을 연다.
/// 위험이 큰 상품(4등급 이상)이나 내 성향보다 위험한 상품은 한 번 확인한 뒤 연다.
Future<void> openProduct(
  BuildContext context,
  Product product, {
  required Profile? profile,
  bool best = false,
}) async {
  final above = Recommender.aboveProfile(product, profile);
  if (product.risk >= 4 || above) {
    final ok = await confirmHighRisk(
      context,
      aboveProfileLabel: above ? profile!.type.label : null,
    );
    if (!ok || !context.mounted) return;
  }
  Navigator.of(context).push(
    fadeRoute<void>(ProductDetailScreen(product: product, best: best)),
  );
}
