import 'package:flutter/foundation.dart';

import '../logic/recommender.dart';
import '../models/profile.dart';

/// 성향 프로필과 보기 설정. 설문·결과·추천 목록·상세·내 정보가 함께 쓴다.
class ProfileProvider extends ChangeNotifier {
  Profile? _profile;
  bool _seniorMode = false;
  bool _easyMode = false;
  bool _marketingConsent = false;
  bool _darkPatternDemo = true;

  Profile? get profile => _profile;

  /// 글씨 크게 보기 (1.25배)
  bool get seniorMode => _seniorMode;

  /// 쉬운 말로 보기. 켜면 글씨도 함께 커진다.
  bool get easyMode => _easyMode;

  /// 광고·혜택 알림 수신 동의. 앱 안에만 있고 실제로 보내지 않는다.
  bool get marketingConsent => _marketingConsent;

  /// 발표용: true면 설문 마지막에 다크패턴 예시(✕), false면 정직한 버전(○)
  bool get darkPatternDemo => _darkPatternDemo;

  void setMarketingConsent(bool value) {
    _marketingConsent = value;
    notifyListeners();
  }

  void setDarkPatternDemo(bool value) {
    _darkPatternDemo = value;
    notifyListeners();
  }

  Profile diagnose({required int age, required Map<String, int> scores}) {
    final result = Recommender.diagnose(age: age, scores: scores);
    _profile = Profile(
      age: age,
      type: result.type,
      notes: result.notes,
      scores: Map.unmodifiable(scores),
    );
    if (age >= 65) {
      _seniorMode = true;
      _easyMode = true;
    }
    notifyListeners();
    return _profile!;
  }

  void setSeniorMode(bool value) {
    _seniorMode = value;
    notifyListeners();
  }

  /// 쉬운 말을 켜면 큰 글씨도 켜고, 끄면 함께 끈다.
  /// 큰 글씨만 따로 켜 두는 것은 setSeniorMode로 할 수 있다.
  void setEasyMode(bool value) {
    _easyMode = value;
    _seniorMode = value;
    notifyListeners();
  }
}
