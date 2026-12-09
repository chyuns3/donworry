import 'package:donworry/viewmodels/profile_provider.dart';
import 'package:donworry/widgets/marketing_consent.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

Widget _wrap(Widget child) =>
    MaterialApp(home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: child)));

void main() {
  testWidgets('다크패턴 예시(✕)는 표시가 붙고 체크된 채로 보인다', (tester) async {
    await tester.pumpWidget(_wrap(MarketingConsent(
      darkPattern: true,
      value: true,
      onChanged: (_) {},
      onSwitchVersion: () {},
    )));
    await tester.pumpAndSettle();

    expect(findTextContaining('다크패턴 예시'), findsOneWidget);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
  });

  testWidgets('정직한 버전(○)은 스위치가 꺼진 채로 무엇을 보내는지 설명한다', (tester) async {
    await tester.pumpWidget(_wrap(MarketingConsent(
      darkPattern: false,
      value: false,
      onChanged: (_) {},
      onSwitchVersion: () {},
    )));
    await tester.pumpAndSettle();

    expect(findTextContaining('정직한 버전'), findsOneWidget);
    expect(findText('혜택 알림 받기 (선택)'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });

  test('광고 수신 동의는 기본값이 꺼져 있고 한 번에 끌 수 있다', () {
    final provider = ProfileProvider();
    expect(provider.marketingConsent, isFalse);
    provider.setMarketingConsent(true);
    provider.setMarketingConsent(false);
    expect(provider.marketingConsent, isFalse);
  });
}
