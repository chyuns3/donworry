import 'package:donworry/data/local_store.dart';
import 'package:donworry/data/mock_products.dart';
import 'package:donworry/data/product_repository.dart';
import 'package:donworry/main.dart';
import 'package:donworry/models/risk.dart';
import 'package:donworry/screens/home_shell.dart';
import 'package:donworry/screens/start_screen.dart';
import 'package:donworry/viewmodels/favorite_provider.dart';
import 'package:donworry/viewmodels/profile_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('진단 결과와 보기 설정은 앱을 다시 켜도 남는다', () async {
    final store = await LocalStore.open();
    final first = ProfileProvider(store: store);
    first.diagnose(age: 70, scores: const {'loss': 0, 'emergency': 2});
    first.setMarketingConsent(false);

    final again = ProfileProvider(store: store);
    expect(again.profile!.age, 70);
    expect(again.profile!.type, RiskType.stable);
    expect(again.profile!.emergency, 2);
    expect(again.easyMode, isTrue);
    expect(again.seniorMode, isTrue);
  });

  test('관심 상품은 id로 저장하고, 상품을 불러온 뒤 같은 순서로 되살린다', () async {
    final store = await LocalStore.open();
    final first = FavoriteProvider(store: store);
    first.toggle(mockProducts[0]);
    first.toggle(mockProducts[3]);

    final again = FavoriteProvider(store: store);
    expect(again.items, isEmpty);
    again.restore(mockProducts);
    expect(again.items.map((p) => p.id), [mockProducts[3].id, mockProducts[0].id]);
  });

  test('처음부터 다시 하기는 저장한 것을 모두 지운다', () async {
    final store = await LocalStore.open();
    final provider = ProfileProvider(store: store);
    provider.diagnose(age: 30, scores: const {'loss': 1});
    await provider.reset();
    expect(ProfileProvider(store: store).profile, isNull);
    expect(store.readSettings(), isEmpty);
  });

  test('저장 형식이 깨져 있으면 처음부터 시작한다', () async {
    SharedPreferences.setMockInitialValues({'profile': '{깨진 값'});
    final store = await LocalStore.open();
    expect(store.readProfile(), isNull);
  });

  testWidgets('진단한 적이 있으면 앱을 켜자마자 추천 화면이 나온다', (tester) async {
    final store = await LocalStore.open();
    await store.writeProfile(30, const {'loss': 1, 'emergency': 2});
    await tester.pumpWidget(DonWorryApp(
      store: store,
      repository: MockProductRepository(delay: Duration.zero),
    ));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.byType(StartScreen), findsNothing);
  });
}
