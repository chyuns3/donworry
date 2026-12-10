// 앱의 예시 데이터(lib/data/mock_products.dart)를 JSON으로 내보낸다.
// dart run tools/finlife/export_mock.dart
import 'dart:convert';
import 'dart:io';

import 'package:donworry/data/mock_products.dart';
import 'package:donworry/models/product.dart';

Map<String, Object?> toJson(Product p) => {
      'id': p.id,
      'name': p.name,
      'provider': p.provider,
      'kind': p.kind.name,
      'risk': p.risk,
      'rate': p.rate,
      if (p.baseRate != null) 'baseRate': p.baseRate,
      'summary': p.summary,
      'months': p.months,
      'minAge': p.minAge,
      'maxAge': p.maxAge,
      'taxFreeEligible': p.taxFreeEligible,
      'maxMonthly': p.maxMonthly,
      'conditions': p.conditions,
      if (p.firstCustomerBonus) 'firstCustomerBonus': true,
      if (p.rateUpTo != null) 'rateUpTo': p.rateUpTo,
      if (p.isExample) 'example': true,
      if (p.rateHistory.isNotEmpty)
        'rateHistory': [
          for (final r in p.rateHistory) {'date': r.date, 'rate': r.rate},
        ],
      if (p.market != null)
        'market': {
          'label': p.market!.label,
          'source': p.market!.source,
          'points': [
            for (final r in p.market!.points) {'date': r.date, 'rate': r.rate},
          ],
        },
    };

void main() {
  const encoder = JsonEncoder.withIndent('  ');
  final saving = mockProducts
      .where((p) => p.kind.isSaving && p.kind != ProductKind.parking)
      .map(toJson)
      .toList();
  final parking =
      mockProducts.where((p) => p.kind == ProductKind.parking).map(toJson).toList();
  final invest = mockProducts.where((p) => !p.kind.isSaving).map(toJson).toList();
  File('tools/finlife/sample_savings.json').writeAsStringSync('${encoder.convert(saving)}\n');
  File('tools/finlife/investments.json').writeAsStringSync('${encoder.convert(invest)}\n');
  // 파킹통장은 금감원 API가 없어 예시 (npm run data가 실제 예금·적금과 함께 db.json에 넣는다)
  File('tools/finlife/parking.json').writeAsStringSync('${encoder.convert(parking)}\n');
  stdout.writeln('예금·적금 ${saving.length}개, 투자 상품 ${invest.length}개를 내보냈어요');
}
