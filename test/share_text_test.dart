import 'package:donworry/data/mock_products.dart';
import 'package:donworry/logic/share_text.dart';
import 'package:donworry/models/profile.dart';
import 'package:donworry/models/risk.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const profile = Profile(age: 70, type: RiskType.stable, scores: {'emergency': 2});

  test('보낼 글에는 성향, 단계, 관심 상품, 투자 권유 아님 문구가 들어간다', () {
    final text = ShareText.build(
      profile: profile,
      favorites: [mockProducts.first, mockProducts.firstWhere((p) => p.id == 'e1')],
      asOf: DateTime(2026, 12, 9),
      isSample: true,
    );
    expect(text, contains('만 70세'));
    expect(text, contains('안정형'));
    expect(text, contains('2단계 목돈 모으기'));
    expect(text, contains(mockProducts.first.name));
    expect(text, contains('원금 손실 가능'));
    expect(text, contains('투자 권유가 아니에요'));
    expect(text, contains('2026.12.09 기준'));
  });

  test('관심 상품이 없으면 그 부분을 빼고, 쉬운 말로도 만든다', () {
    final text = ShareText.build(
      profile: profile,
      favorites: const [],
      asOf: DateTime(2026, 12, 9),
      isSample: true,
      easy: true,
    );
    expect(text, isNot(contains('눈여겨본 곳')));
    expect(text, contains('큰돈 모으기'));
    expect(text, contains('투자 권유가 아니에요'));
  });
}
