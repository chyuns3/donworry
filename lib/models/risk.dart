/// 투자 성향 5단계. level이 높을수록 더 큰 위험을 감수할 수 있다.
/// 상품의 위험 등급(1~5)이 성향 level 이하일 때만 추천한다 (적합성 원칙).
enum RiskType {
  stable(1, '안정형', '원금을 지키는 게 가장 중요해요',
      '넣은 돈이 줄어들면 안 돼요'),
  stableSeeking(2, '안정추구형', '원금은 지키면서 조금 더 받고 싶어요',
      '넣은 돈은 지키고, 이자를 조금 더 받고 싶어요'),
  neutral(3, '위험중립형', '어느 정도 오르내림은 괜찮아요',
      '돈이 조금 줄었다 늘었다 해도 기다릴 수 있어요'),
  active(4, '적극투자형', '손실을 감수하고 수익을 노려요',
      '돈이 줄어들 수 있어도 더 불리고 싶어요'),
  aggressive(5, '공격투자형', '큰 손실도 감수하고 높은 수익을 노려요',
      '돈이 많이 줄어들 수 있어도 크게 불리고 싶어요');

  const RiskType(this.level, this.label, this.summary, this.easySummary);

  final int level;
  final String label;
  final String summary;

  /// 쉬운 말로 보기에서 쓰는 설명
  final String easySummary;

  static RiskType fromLevel(int level) =>
      RiskType.values[level.clamp(1, 5) - 1];

  /// 추천 비율: (이름, 퍼센트, 위험 등급)
  List<(String, int, int)> get allocation => switch (this) {
        RiskType.stable => const [('예금·적금', 100, 1)],
        RiskType.stableSeeking => const [('예금·적금', 70, 1), ('채권형', 30, 2)],
        RiskType.neutral => const [
            ('예금·적금', 50, 1),
            ('채권형', 20, 2),
            ('지수 ETF', 30, 3),
          ],
        RiskType.active => const [
            ('예금·적금', 30, 1),
            ('채권형', 10, 2),
            ('지수 ETF', 40, 3),
            ('주식', 20, 4),
          ],
        RiskType.aggressive => const [
            ('예금·적금', 20, 1),
            ('지수 ETF', 40, 3),
            ('주식', 30, 4),
            ('코인', 10, 5),
          ],
      };
}

String riskLabel(int level, {bool easy = false}) => easy
    ? switch (level) {
        1 => '줄어들 걱정 없어요',
        2 => '조금 오르내려요',
        3 => '꽤 오르내려요',
        4 => '많이 오르내려요',
        _ => '크게 잃을 수 있어요',
      }
    : switch (level) {
        1 => '매우 낮은 위험',
        2 => '낮은 위험',
        3 => '보통 위험',
        4 => '높은 위험',
        _ => '매우 높은 위험',
      };
