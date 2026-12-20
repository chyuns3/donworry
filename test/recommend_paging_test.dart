import 'package:donworry/data/product_repository.dart';
import 'package:donworry/models/market_stats.dart';
import 'package:donworry/models/product.dart';
import 'package:donworry/screens/all_products_screen.dart';
import 'package:donworry/screens/recommend_screen.dart';
import 'package:donworry/screens/search_screen.dart';
import 'package:donworry/viewmodels/favorite_provider.dart';
import 'package:donworry/viewmodels/product_provider.dart';
import 'package:donworry/viewmodels/profile_provider.dart';
import 'package:donworry/viewmodels/browse_provider.dart';
import 'package:donworry/viewmodels/search_provider.dart';
import 'package:donworry/widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'helpers.dart';

class FakeRepository implements ProductRepository {
  FakeRepository(this.products);

  final List<Product> products;

  @override
  DateTime get asOf => DateTime(2026, 12, 10);

  @override
  bool get isSample => true;

  @override
  String get source => '';

  @override
  Future<List<Product>> fetchProducts() async => products;

  @override
  Future<MarketStats?> fetchStats() async => null;
}

/// 예금 25개 + 위험한 코인 1개
final products = [
  for (var i = 0; i < 25; i++)
    Product(
      id: 'd$i',
      name: '예금 $i호',
      provider: '가은행',
      kind: ProductKind.deposit,
      risk: 1,
      rate: 4 - i * 0.05,
      summary: '',
    ),
  const Product(
    id: 'c1',
    name: '코인',
    provider: '가상자산',
    kind: ProductKind.crypto,
    risk: 5,
    rate: 0,
    summary: '',
  ),
];

Future<void> pumpList(WidgetTester tester) async {
  // 화면을 길게 해서 보이는 카드가 모두 그려지게 한다
  tester.view.physicalSize = const Size(400, 20000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final profile = ProfileProvider()
    ..diagnose(age: 30, scores: {
      'purpose': 1, 'period': 1, 'loss': 0, 'experience': 0, 'emergency': 2, 'share': 1,
    });
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: profile),
      ChangeNotifierProvider(create: (_) => FavoriteProvider()),
      ChangeNotifierProvider(create: (_) => SearchProvider()),
      ChangeNotifierProvider(create: (_) => BrowseProvider()),
      ChangeNotifierProvider(create: (_) => ProductProvider(FakeRepository(products))),
    ],
    child: const MaterialApp(home: Scaffold(body: RecommendScreen())),
  ));
  await tester.pump(); // 상품 받기
  await tester.pump(const Duration(milliseconds: 100)); // 첫 묶음과 '불러오는 중'이 그려짐
}

int cards(WidgetTester tester) => find.byType(ProductCard).evaluate().length;

void main() {
  testWidgets('6개씩 보여 주고, 끝에 닿으면 불러오는 중 → 18개 뒤에는 더 많은 상품 보기', (tester) async {
    await pumpList(tester);
    // 처음 6개 + 끝의 '불러오는 중'
    expect(findText('상품을 더 불러오고 있어요'), findsOneWidget);
    expect(cards(tester), 6);

    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    expect(cards(tester), 12);

    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    expect(cards(tester), 18);

    // 세 번째부터는 저절로 불러오지 않고 버튼
    await tester.pump(const Duration(seconds: 2));
    expect(cards(tester), 18);
    expect(findText('상품을 더 불러오고 있어요'), findsNothing);
    expect(findText('더 많은 상품 보기 (7개 더)'), findsOneWidget);

    await tester.tap(findText('더 많은 상품 보기 (7개 더)'));
    await tester.pumpAndSettle();
    expect(find.byType(AllProductsScreen), findsOneWidget);
    expect(cards(tester), 25, reason: '고른 분류의 상품을 모두 (성향보다 위험한 코인은 빼고)');
  });

  testWidgets('분류: 처음은 설문대로, 끄면 빈 안내, 전체보기면 위험한 상품도 경고와 함께', (tester) async {
    await pumpList(tester);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.textContaining('내 성향보다 위험해요'), findsNothing);

    // 안정형·비상금 있음 → 예금·적금만 켜져 있다. 예금을 끄면 맞는 상품이 없다
    await tester.tap(findText('예금'));
    await tester.pumpAndSettle();
    expect(findTextContaining('고른 분류에 맞는 상품이 없어요'), findsOneWidget);

    await tester.tap(findText('전체보기'));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    await tester.tap(findText('더 많은 상품 보기 (8개 더)'));
    await tester.pumpAndSettle();
    expect(cards(tester), 26);
    expect(findText('내 성향보다 위험해요'), findsOneWidget);
  });

  testWidgets('검색 버튼을 누르면 검색 화면, 최근 검색어가 남는다', (tester) async {
    await pumpList(tester);
    await tester.tap(find.byTooltip('상품 검색'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchScreen), findsOneWidget);
    expect(findText('아직 찾아본 말이 없어요'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '예금 24');
    await tester.pumpAndSettle();
    expect(findText('1개 찾았어요'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('검색어 지우기'));
    await tester.pumpAndSettle();
    expect(findText('예금 24'), findsOneWidget, reason: '최근 검색어');

    await tester.tap(find.byTooltip('예금 24 지우기'));
    await tester.pumpAndSettle();
    expect(findText('아직 찾아본 말이 없어요'), findsOneWidget);
  });

  testWidgets('분류 버튼은 골라도 크기가 같아 줄 수가 바뀌지 않는다 (360px, 큰 글씨)', (tester) async {
    tester.view.physicalSize = const Size(360, 20000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final profile = ProfileProvider()
      ..diagnose(age: 30, scores: {
        'purpose': 1, 'period': 1, 'loss': 0, 'experience': 0, 'emergency': 2, 'share': 1,
      });
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: profile),
        ChangeNotifierProvider(create: (_) => FavoriteProvider()),
        ChangeNotifierProvider(create: (_) => SearchProvider()),
        ChangeNotifierProvider(create: (_) => BrowseProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider(FakeRepository(products))),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: const Scaffold(body: RecommendScreen()),
      ),
    ));
    await tester.pumpAndSettle();

    final labels = ['예금', '적금', '입출금', '고위험', '전체보기'];
    Size sizeOf(String l) => tester.getSize(
        find.ancestor(of: findText(l), matching: find.byType(InkWell)).first);
    Rect rowOf(String l) => tester.getRect(find
        .ancestor(of: findText('전체보기'), matching: find.byType(Wrap))
        .first);
    final before = {for (final l in labels) l: sizeOf(l)};
    final wrapBefore = rowOf('전체보기');

    await tester.tap(findText('전체보기'));
    await tester.pumpAndSettle();

    for (final l in labels) {
      expect(sizeOf(l), before[l], reason: '$l 버튼 크기가 바뀜');
    }
    expect(rowOf('전체보기').height, wrapBefore.height);
    expect(tester.takeException(), isNull);
  });
}
