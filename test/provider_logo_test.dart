import 'package:donworry/models/product.dart';
import 'package:donworry/widgets/provider_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Product product({String provider = '주식회사 카카오뱅크', String? code, ProductKind kind = ProductKind.savings}) =>
    Product(
      id: 'x',
      name: '상품',
      provider: provider,
      providerCode: code,
      kind: kind,
      risk: kind.isSaving ? 1 : 3,
      rate: 3,
      summary: '',
    );

Future<void> show(WidgetTester tester, Product p) => tester.pumpWidget(
      MaterialApp(home: Center(child: ProviderLogo(product: p))),
    );

void main() {
  test('글자 아이콘은 \'주식회사\'를 빼고 첫 글자', () {
    expect(ProviderLogo.initial('주식회사 카카오뱅크'), '카');
    expect(ProviderLogo.initial('OK저축은행'), 'O');
  });

  testWidgets('로고 코드가 없는 예금·적금은 글자 아이콘', (tester) async {
    await show(tester, product());
    expect(find.text('카'), findsOneWidget);
  });

  testWidgets('투자 예시 상품은 종류 아이콘', (tester) async {
    await show(tester, product(provider: '예시자산운용', kind: ProductKind.etf));
    expect(find.byIcon(Icons.pie_chart_outline), findsOneWidget);
  });

  testWidgets('로고 코드가 있으면 assets/logos/<코드>.png를 쓴다', (tester) async {
    await show(tester, product(code: '0015130'));
    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as AssetImage).assetName, 'assets/logos/0015130.png');
  });
}
