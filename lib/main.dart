import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/easy.dart';
import 'app/motion.dart';
import 'app/theme.dart';
import 'data/json_server_repository.dart';
import 'data/local_store.dart';
import 'data/product_repository.dart';
import 'data/user_data_repository.dart';
import 'screens/home_shell.dart';
import 'screens/start_screen.dart';
import 'viewmodels/favorite_provider.dart';
import 'viewmodels/product_provider.dart';
import 'viewmodels/profile_provider.dart';
import 'viewmodels/browse_provider.dart';
import 'viewmodels/search_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await LocalStore.open();
  runApp(DonWorryApp(store: store));
}

/// 기본은 json-server. 서버 없이 볼 때는 --dart-define=DATA=mock
ProductRepository _defaultRepository() =>
    const String.fromEnvironment('DATA') == 'mock'
        ? MockProductRepository()
        : JsonServerProductRepository();

/// 진단 결과·관심 상품을 json-server에도 쓴다. 예시 데이터 모드면 보내지 않는다.
UserDataRepository _defaultUserData() =>
    const String.fromEnvironment('DATA') == 'mock'
        ? const NoUserDataRepository()
        : JsonServerUserDataRepository();

/// 가로로 긴 화면에서 앱을 보여 줄 최대 너비
const phoneMaxWidth = 480.0;

class DonWorryApp extends StatelessWidget {
  const DonWorryApp({super.key, this.repository, this.store, this.userData});

  /// 테스트나 json-server 연결 때 바꿔 끼운다.
  final ProductRepository? repository;

  /// 휴대폰 저장소. 테스트에서는 null이라 아무것도 저장하지 않는다.
  final LocalStore? store;

  /// json-server 쓰기. 비워 두면 휴대폰 저장소가 있을 때만(실제 실행) 서버에 쓴다 (테스트는 안 씀).
  final UserDataRepository? userData;

  UserDataRepository get _userData =>
      userData ?? (store == null ? const NoUserDataRepository() : _defaultUserData());

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
            create: (_) => ProfileProvider(store: store, remote: _userData)),
        ChangeNotifierProvider(
            create: (_) => FavoriteProvider(store: store, remote: _userData)),
        ChangeNotifierProvider(create: (_) => SearchProvider(store: store)),
        ChangeNotifierProvider(create: (_) => BrowseProvider(store: store)),
        ChangeNotifierProvider(
          create: (context) {
            final products = ProductProvider(repository ?? _defaultRepository());
            // 상품을 불러오면 저장해 둔 관심 상품을 되살린다.
            final favorites = context.read<FavoriteProvider>();
            products.future.then(favorites.restore, onError: (_) {});
            return products;
          },
        ),
      ],
      child: MaterialApp(
        title: '돈워리',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        // 글씨 크게 보기: 켜고 끌 때 글씨가 부드럽게 커지고 작아진다.
        // 쉬운 말로 보기: EasyMode로 감싸 화면마다 쉬운 말을 고르게 한다.
        builder: (context, child) => Selector<ProfileProvider, (bool, bool)>(
          selector: (_, p) => (p.seniorMode, p.easyMode),
          builder: (context, mode, _) => EasyMode(
            enabled: mode.$2,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: mode.$1 ? 1.25 : 1.0),
              duration: Motion.of(context, Motion.base),
              curve: Motion.curve,
              builder: (context, scale, _) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                // PC 웹처럼 가로로 긴 화면에서만 휴대폰 너비로 가운데에 보여 준다.
                // 세로 화면(휴대폰·에뮬레이터 세로 모드)은 너비가 넓어도 꽉 채운다.
                child: MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height
                    ? ColoredBox(
                        color: AppColors.outside,
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: phoneMaxWidth),
                            child: child!,
                          ),
                        ),
                      )
                    : child!,
              ),
            ),
          ),
        ),
        // 진단한 적이 있으면 바로 추천 화면부터
        home: Builder(
          builder: (context) => context.read<ProfileProvider>().profile == null
              ? const StartScreen()
              : const HomeShell(),
        ),
      ),
    );
  }
}
