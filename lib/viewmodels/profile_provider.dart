import 'package:flutter/foundation.dart';

import '../data/local_store.dart';
import '../logic/recommender.dart';
import '../models/profile.dart';

/// 성향 프로필과 보기 설정. 설문·결과·추천 목록·상세·내 정보가 함께 쓴다.
/// store가 있으면 휴대폰에 저장하고, 앱을 다시 켜면 불러온다 (테스트에서는 null).
class ProfileProvider extends ChangeNotifier {
  ProfileProvider({LocalStore? store}) : _store = store {
    final settings = store?.readSettings() ?? const {};
    _seniorMode = settings['senior'] ?? false;
    _easyMode = settings['easy'] ?? false;
    _marketingConsent = settings['marketing'] ?? false;
    _darkPatternDemo = settings['darkPatternDemo'] ?? true;
    final saved = store?.readProfile();
    if (saved != null) _profile = _build(saved.age, saved.scores);
  }

  final LocalStore? _store;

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

  static Profile _build(int age, Map<String, int> scores) {
    final result = Recommender.diagnose(age: age, scores: scores);
    return Profile(
      age: age,
      type: result.type,
      notes: result.notes,
      scores: Map.unmodifiable(scores),
    );
  }

  void _changed() {
    _store?.writeSettings({
      'senior': _seniorMode,
      'easy': _easyMode,
      'marketing': _marketingConsent,
      'darkPatternDemo': _darkPatternDemo,
    });
    notifyListeners();
  }

  void setMarketingConsent(bool value) {
    _marketingConsent = value;
    _changed();
  }

  void setDarkPatternDemo(bool value) {
    _darkPatternDemo = value;
    _changed();
  }

  Profile diagnose({required int age, required Map<String, int> scores}) {
    _profile = _build(age, scores);
    _store?.writeProfile(age, scores);
    if (age >= 65) {
      _seniorMode = true;
      _easyMode = true;
    }
    _changed();
    return _profile!;
  }

  void setSeniorMode(bool value) {
    _seniorMode = value;
    _changed();
  }

  /// 쉬운 말을 켜면 큰 글씨도 켜고, 끄면 함께 끈다.
  /// 큰 글씨만 따로 켜 두는 것은 setSeniorMode로 할 수 있다.
  void setEasyMode(bool value) {
    _easyMode = value;
    _seniorMode = value;
    _changed();
  }

  /// 처음부터 다시 하기: 진단 결과와 설정을 지운다.
  Future<void> reset() async {
    await _store?.clear();
    _profile = null;
    _seniorMode = false;
    _easyMode = false;
    _marketingConsent = false;
    _darkPatternDemo = true;
    notifyListeners();
  }
}
