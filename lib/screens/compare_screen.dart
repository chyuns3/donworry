import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/easy.dart';
import '../app/format.dart';
import '../app/motion.dart';
import '../app/theme.dart';
import '../logic/browse.dart';
import '../logic/recommender.dart';
import '../models/product.dart';
import '../models/profile.dart';
import '../models/risk.dart';
import '../viewmodels/product_provider.dart';
import '../viewmodels/profile_provider.dart';
import '../widgets/common.dart';
import '../widgets/provider_logo.dart';

/// 상세 화면의 '비교'에서 연다: 같은 종류 상품 하나를 고르게 하고, 고르면 비교 화면으로.
Future<void> startCompare(BuildContext context, Product product) async {
  final profile = context.read<ProfileProvider>().profile;
  final all = await context.read<ProductProvider>().future;
  if (!context.mounted) return;
  final others = compareCandidates(all, product, profile);
  final picked = await showModalBottomSheet<Product>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _PickSheet(products: others, profile: profile),
  );
  if (picked == null || !context.mounted) return;
  Navigator.of(context).push(fadeRoute<void>(CompareScreen(left: product, right: picked)));
}

/// 비교할 수 있는 상품: 같은 분류(예금/적금/입출금/투자), 내 나이에 가입할 수 있는 것, 추천 순서.
/// 성향보다 위험한 상품은 고른 상품이 그런 상품일 때만 함께 (적합성 원칙).
List<Product> compareCandidates(List<Product> all, Product product, Profile? profile) {
  final filter = ProductFilter.of(product);
  if (profile == null) {
    return all.where((p) => p != product && ProductFilter.of(p) == filter).toList()
      ..sort((a, b) => b.rate.compareTo(a.rate));
  }
  final list = Browse.list(
    all,
    profile,
    {filter},
    showAll: Recommender.aboveProfile(product, profile),
  );
  return list.where((p) => p != product && ProductFilter.of(p) == filter).toList();
}

class _PickSheet extends StatelessWidget {
  const _PickSheet({required this.products, required this.profile});

  final List<Product> products;
  final Profile? profile;

  @override
  Widget build(BuildContext context) {
    final easy = EasyMode.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      builder: (context, controller) => SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
              child: Text(say(context, '무엇과 비교할까요', '어느 것과 견줘 볼까요'), style: AppText.heading),
            ),
            Expanded(
              child: products.isEmpty
                  ? Center(
                      child: Text(say(context, '비교할 같은 종류 상품이 없어요', '견줄 곳이 없어요'),
                          style: AppText.body),
                    )
                  : ListView.builder(
                      controller: controller,
                      itemCount: products.length,
                      itemBuilder: (context, i) {
                        final p = products[i];
                        return ListTile(
                          leading: ProviderLogo(product: p),
                          title: Text(p.name,
                              style: AppText.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(p.provider, style: AppText.caption),
                          trailing: Text(
                            p.kind.isSaving
                                ? '${easy ? '' : '연 '}${pct(p.rate)}%'
                                : '${pct(p.rate)}%',
                            style: AppText.label.copyWith(
                              color: p.kind.isSaving ? AppColors.accent : AppColors.text,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onTap: () => Navigator.of(context).pop(p),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 두 상품을 나란히. 항목마다 왼쪽·오른쪽 값을 한 줄에, 더 나은 쪽은 강조색으로.
/// Stateless: 두 상품과 진단은 바뀌지 않고 읽어서 그리기만 해서
class CompareScreen extends StatelessWidget {
  const CompareScreen({super.key, required this.left, required this.right});

  final Product left;
  final Product right;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>().profile;
    final easy = EasyMode.of(context);
    final saving = left.kind.isSaving && right.kind.isSaving;

    // 이자 계산은 두 상품에 같은 금액으로 (적금은 두 한도 중 작은 것과 10만 원 중 작은 값)
    final monthly = [100000, ?left.maxMonthly, ?right.maxMonthly].reduce(math.min);
    final isMonthly = left.kind == ProductKind.savings;
    final amount = isMonthly ? monthly : 1000000;
    int net(Product p) => Recommender.interest(p, amount, profile).net;

    String joinRule(Product p) {
      final rules = [
        if (p.minAge != null) '만 ${p.minAge}세부터',
        if (p.maxAge != null) '만 ${p.maxAge}세까지',
        if (p.firstCustomerOnly) easy ? '처음인 사람만' : '첫 거래 고객만',
      ];
      return rules.isEmpty ? say(context, '누구나', '누구나') : rules.join(' · ');
    }

    final rows = <_Row>[
      _Row(saving ? say(context, '최대 금리', '1년에 최대') : say(context, '기대 수익', '보통 늘어난 정도'),
          '${saving ? '연 ' : ''}${pct(left.rate)}%', '${saving ? '연 ' : ''}${pct(right.rate)}%',
          better: left.rate.compareTo(right.rate)),
      if (saving) ...[
        _Row(say(context, '기본 금리', '조건 없이'), '연 ${pct(ProductSort.baseOf(left))}%',
            '연 ${pct(ProductSort.baseOf(right))}%',
            better: ProductSort.baseOf(left).compareTo(ProductSort.baseOf(right))),
        _Row(
          isMonthly
              ? say(context, '한 달 ${manWon(amount)}씩 ${left.months}개월 · 세후 이자',
                  '한 달 ${manWon(amount)}씩 넣으면 · 세금 떼고')
              : say(context, '${manWon(amount)} 맡기면 · 세후 이자', '${manWon(amount)} 넣으면 · 세금 떼고'),
          won(net(left)),
          won(net(right)),
          better: net(left).compareTo(net(right)),
        ),
        _Row(say(context, '기간', '기간'), '${left.months}개월', '${right.months}개월'),
        if (isMonthly)
          _Row(say(context, '한 달 한도', '한 달에 넣을 수 있는 돈'),
              left.maxMonthly == null ? '없음' : manWon(left.maxMonthly!),
              right.maxMonthly == null ? '없음' : manWon(right.maxMonthly!)),
      ],
      _Row(say(context, '예금자보호', '은행이 망해도'),
          left.depositProtected ? say(context, '1억 원까지', '1억 원까지 돌려받아요') : say(context, '안 돼요', '못 돌려받아요'),
          right.depositProtected ? say(context, '1억 원까지', '1억 원까지 돌려받아요') : say(context, '안 돼요', '못 돌려받아요')),
      _Row(say(context, '위험', '위험'), riskLabel(left.risk, easy: easy), riskLabel(right.risk, easy: easy),
          better: right.risk.compareTo(left.risk)),
      _Row(say(context, '가입 조건', '누가 들 수 있나'), joinRule(left), joinRule(right)),
    ];

    // 가장 중요한 차이를 맨 위에 한두 문장으로
    String short(Product p) => p.name.length > 12 ? '${p.name.substring(0, 12)}…' : p.name;
    final summary = <String>[];
    if (saving) {
      final diff = net(left) - net(right);
      if (diff != 0) {
        final win = diff > 0 ? left : right;
        summary.add(say(context, '같은 돈이면 ${short(win)} 쪽이 이자를 ${won(diff.abs())} 더 줘요',
            '같은 돈이면 ${short(win)} 쪽이 이자를 ${won(diff.abs())} 더 줘요'));
      }
      final baseDiff = ProductSort.baseOf(left).compareTo(ProductSort.baseOf(right));
      final rateDiff = left.rate.compareTo(right.rate);
      if (baseDiff != 0 && rateDiff != 0 && baseDiff != rateDiff) {
        final safe = baseDiff > 0 ? left : right;
        summary.add(say(context, '우대 조건을 못 채우면 ${short(safe)} 쪽이 더 나아요',
            '조건을 못 채우면 ${short(safe)} 쪽이 더 나아요'));
      }
    } else if (left.risk != right.risk) {
      final calm = left.risk < right.risk ? left : right;
      summary.add(say(context, '${short(calm)} 쪽이 덜 위험해요', '${short(calm)} 쪽이 덜 위험해요'));
    }

    return Scaffold(
      appBar: AppBar(title: Text(say(context, '상품 비교', '견줘 보기'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          AppCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _Head(product: left)),
                const SizedBox(width: 12),
                Expanded(child: _Head(product: right)),
              ],
            ),
          ),
          if (summary.isNotEmpty) ...[
            const SizedBox(height: 12),
            AppCard(
              color: AppColors.accentSoft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final line in summary)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(Icons.lightbulb_outline, size: 18, color: AppColors.accent),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              keepWords(line),
                              style: AppText.body.copyWith(
                                color: AppColors.text,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) const Divider(height: 20, color: AppColors.line),
                  _RowView(row: rows[i]),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            keepWords(saving
                ? say(context, '최대 금리는 우대 조건을 모두 채웠을 때예요. 이자는 최대 금리, 단리로 어림한 값이에요.',
                    '최대 이자는 조건을 다 채웠을 때예요. 대강 셈한 값이에요.')
                : say(context, '기대 수익은 지난 결과일 뿐, 앞으로도 그렇다는 약속이 아니에요.',
                    '지난번에 그랬을 뿐, 앞으로도 그렇다는 약속이 아니에요.')),
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProviderLogo(product: product, size: 32),
        const SizedBox(height: 8),
        Text(product.provider, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 2),
        Text(
          product.name,
          style: AppText.label.copyWith(fontWeight: FontWeight.w600),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _Row {
  const _Row(this.label, this.left, this.right, {this.better = 0});

  final String label;
  final String left;
  final String right;

  /// 양수면 왼쪽이, 음수면 오른쪽이 더 낫다. 0이면 표시하지 않음.
  final int better;
}

class _RowView extends StatelessWidget {
  const _RowView({required this.row});

  final _Row row;

  @override
  Widget build(BuildContext context) {
    // 더 나은 쪽은 강조색 바탕 + 체크, 못한 쪽은 흐리게. 차이가 없으면 둘 다 보통 글씨.
    final decided = row.better != 0;
    Widget value(String text, bool good) {
      final label = Text(
        keepWords(text),
        style: AppText.label.copyWith(
          fontSize: 16,
          fontWeight: good ? FontWeight.w700 : FontWeight.w500,
          color: good
              ? AppColors.accent
              : (decided ? AppColors.textMuted : AppColors.text),
        ),
      );
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: good ? AppColors.accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: good
            ? Row(
                children: [
                  const Icon(Icons.check_circle, size: 16, color: AppColors.accent),
                  const SizedBox(width: 4),
                  Flexible(child: label),
                ],
              )
            : label,
      );
    }
    return Semantics(
      label: '${row.label}: 왼쪽 ${row.left}, 오른쪽 ${row.right}'
          '${row.better > 0 ? ', 왼쪽이 나아요' : row.better < 0 ? ', 오른쪽이 나아요' : ''}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(keepWords(row.label), style: AppText.caption),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: value(row.left, row.better > 0)),
              const SizedBox(width: 8),
              Expanded(child: value(row.right, row.better < 0)),
            ],
          ),
        ],
      ),
    );
  }
}
