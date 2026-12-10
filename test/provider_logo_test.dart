import 'package:donworry/models/product.dart';
import 'package:donworry/widgets/provider_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Product product({String provider = '주식회사 카카오뱅크', String? code, String? color, ProductKind kind = ProductKind.savings}) =>
    Product(
      id: 'x',
      name: '상품',
      provider: provider,
      providerCode: code,
      providerColor: color,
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

  testWidgets('로고가 없으면 회사 대표 색 바탕, 밝은 색이면 글자를 어둡게', (tester) async {
    await show(tester, product(provider: '새은행', color: '#004097'));
    var text = tester.widget<Text>(find.text('새'));
    expect(text.style!.color, Colors.white);
    final box = tester.widget<Container>(
        find.ancestor(of: find.text('새'), matching: find.byType(Container)).first);
    expect(box.color, const Color(0xFF004097));

    await show(tester, product(provider: '노랑은행', color: '#FFE400'));
    text = tester.widget<Text>(find.text('노'));
    expect(text.style!.color, isNot(Colors.white));
  });

  test('대표 색 글자를 읽는다', () {
    expect(ProviderLogo.parseColor('#0BA744'), const Color(0xFF0BA744));
    expect(ProviderLogo.parseColor('green'), isNull);
    expect(ProviderLogo.parseColor(null), isNull);
  });
}
