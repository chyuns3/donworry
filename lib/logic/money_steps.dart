import '../models/profile.dart';

/// 돈 모으는 순서: 비상금 → 목돈(예금·적금) → 불리기(투자).
/// 앞 단계를 건너뛰면 손실이 났을 때 급하게 팔게 되므로 순서대로 권한다.
class MoneyStep {
  const MoneyStep(this.title, this.easyTitle, this.description, this.easyDescription);

  final String title;
  final String easyTitle;
  final String description;
  final String easyDescription;
}

const moneySteps = <MoneyStep>[
  MoneyStep(
    '비상금 마련',
    '급할 때 쓸 돈',
    '석 달 생활비를 언제든 꺼낼 수 있는 곳에 두어요',
    '석 달 생활비를 바로 꺼낼 수 있게 따로 두세요',
  ),
  MoneyStep(
    '목돈 모으기',
    '큰돈 모으기',
    '예금·적금으로 원금을 지키며 모아요',
    '은행 예금·적금으로 줄어들 걱정 없이 모으세요',
  ),
  MoneyStep(
    '조금 더 불리기',
    '조금 더 늘리기',
    '당분간 안 쓸 돈만 성향에 맞게 투자해요',
    '한동안 안 쓸 돈만 조금씩 투자해 보세요',
  ),
];

class MoneySteps {
  MoneySteps._();

  /// 지금 어느 단계인지 (0부터).
  /// 비상금이 석 달 치가 안 되면 0, 성향이 안정형·안정추구형이면 1, 그 밖에는 2.
  static int current(Profile profile) {
    final emergency = profile.emergency ?? 0;
    if (emergency < 2) return 0;
    if (profile.type.level <= 2) return 1;
    return 2;
  }

  /// 비상금 목표를 계산할 때 쓰는 한 달 생활비 (사용자가 바꿀 수 있다)
  static const monthlyLiving = 2000000;
  static const emergencyTarget = monthlyLiving * 3;
}
