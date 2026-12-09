import 'package:donworry/logic/money_steps.dart';
import 'package:donworry/models/profile.dart';
import 'package:donworry/models/risk.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('비상금이 석 달 치가 안 되면 1단계(비상금)부터', () {
    for (final e in [0, 1]) {
      final p = Profile(age: 25, type: RiskType.neutral, scores: {'emergency': e});
      expect(MoneySteps.current(p), 0);
    }
  });

  test('비상금이 있고 안정형이면 2단계(목돈), 위험중립형 이상이면 3단계(불리기)', () {
    const stable = Profile(age: 40, type: RiskType.stableSeeking, scores: {'emergency': 2});
    const neutral = Profile(age: 40, type: RiskType.neutral, scores: {'emergency': 2});
    expect(MoneySteps.current(stable), 1);
    expect(MoneySteps.current(neutral), 2);
  });

  test('설문 답이 없으면 비상금부터 권한다', () {
    const p = Profile(age: 30, type: RiskType.aggressive);
    expect(MoneySteps.current(p), 0);
  });
}
