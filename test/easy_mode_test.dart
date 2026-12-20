import 'package:donworry/data/mock_products.dart';
import 'package:donworry/app/format.dart';
import 'package:donworry/logic/recommender.dart';
import 'package:donworry/logic/survey.dart';
import 'package:donworry/main.dart';
import 'package:donworry/models/product.dart';
import 'package:donworry/models/profile.dart';
import 'package:donworry/models/risk.dart';
import 'package:donworry/viewmodels/profile_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  test('쉬운 말을 켜면 큰 글씨도 켜지고, 끄면 함께 꺼진다', () {
    final provider = ProfileProvider();
    provider.setEasyMode(true);
    expect(provider.easyMode, isTrue);
    expect(provider.seniorMode, isTrue);
    provider.setEasyMode(false);
    expect(provider.seniorMode, isFalse);
  });

  test('만 65세 이상이면 쉬운 말과 큰 글씨가 자동으로 켜진다', () {
    final provider = ProfileProvider();
    provider.diagnose(age: 70, scores: const {'loss': 0, 'emergency': 2});
    expect(provider.easyMode, isTrue);
    expect(provider.seniorMode, isTrue);
    expect(provider.profile!.emergency, 2);
  });

  test('쉬운 말 설명은 퍼센트 대신 실제 금액으로 말한다', () {
    const profile = Profile(age: 25, type: RiskType.stable);
    final deposit = mockProducts.firstWhere((p) => p.id == 'd1');
    final easy = Recommender.reason(deposit, profile, easy: true);
    expect(easy, contains('100만 원'));
    expect(easy, isNot(contains('세후')));
    // 보통 말은 그대로
    expect(Recommender.reason(deposit, profile), contains('세후'));
  });

  test('쉬운 말이 없는 선택지는 원래 말을 쓴다', () {
    final loss = surveyQuestions.firstWhere((q) => q.id == 'loss');
    expect(loss.options[1].text(true), '90만 원이 돼도 괜찮아요');
    expect(loss.options[1].text(false), '10% 정도 줄어도 괜찮아요');
    expect(surveyQuestions.first.options.first.text(true), '곧 생활비로 써야 해요');
  });

  testWidgets('시작 화면에서 쉬운 말로 크게 보기를 켜면 문장이 바뀐다', (tester) async {
    await tester.pumpWidget(const DonWorryApp());
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(findTextContaining('3분이면 찾을 수 있어요'), findsOneWidget);
    await tester.ensureVisible(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(findTextContaining('3분이면 찾아 드려요'), findsOneWidget);
  });

  test('쉬운 말 적금 설명은 한 달 한도보다 많이 넣는다고 계산하지 않는다', () {
    const profile = Profile(age: 72, type: RiskType.stable);
    const limited = Product(
      id: 'lim',
      name: '한도 적금',
      provider: '가은행',
      kind: ProductKind.savings,
      risk: 1,
      rate: 6,
      summary: '',
      maxMonthly: 300000,
    );
    final easy = Recommender.reason(limited, profile, easy: true);
    expect(easy, contains('매달 30만 원씩'));
    expect(easy, isNot(contains('100만 원')));
    final expected = Recommender.interest(limited, 300000, profile).net;
    expect(easy, contains(won(expected)));
  });
}
