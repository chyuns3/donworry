import 'risk.dart';

class Profile {
  const Profile({required this.age, required this.type, this.notes = const []});

  final int age;
  final RiskType type;

  /// 진단 규칙 때문에 성향을 낮춘 이유 (결과 화면에 그대로 보여 준다)
  final List<String> notes;

  bool get isSenior => age >= 65;
}
