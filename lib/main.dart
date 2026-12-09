import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/easy.dart';
import 'app/motion.dart';
import 'app/theme.dart';
import 'data/product_repository.dart';
import 'screens/start_screen.dart';
import 'viewmodels/favorite_provider.dart';
import 'viewmodels/product_provider.dart';
import 'viewmodels/profile_provider.dart';

void main() {
  runApp(const DonWorryApp());
}

class DonWorryApp extends StatelessWidget {
  const DonWorryApp({super.key, this.repository});

  /// 테스트나 json-server 연결 때 바꿔 끼운다.
  final ProductRepository? repository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
        ChangeNotifierProvider(
          create: (_) => ProductProvider(repository ?? MockProductRepository()),
        ),
        ChangeNotifierProvider(create: (_) => FavoriteProvider()),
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
                // 웹·태블릿처럼 넓은 화면에서는 휴대폰 너비로 가운데에 보여 준다.
                child: ColoredBox(
                  color: const Color(0xFFE4E6E2),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: child!,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        home: const StartScreen(),
      ),
    );
  }
}
