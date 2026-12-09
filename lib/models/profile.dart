import 'risk.dart';

class Profile {
  const Profile({
    required this.age,
    required this.type,
    this.notes = const [],
    this.scores = const {},
  });

  final int age;
  final RiskType type;

  /// 진단 규칙 때문에 성향을 낮춘 이유 (결과 화면에 그대로 보여 준다)
  final List<String> notes;

  /// 설문 답 점수 (돈 모으는 순서에서 비상금 여부를 본다)
  final Map<String, int> scores;

  bool get isSenior => age >= 65;

  /// 비상금 답: 0 없음, 1 한두 달, 2 석 달 넘게. 답이 없으면 null
  int? get emergency => scores['emergency'];
}
