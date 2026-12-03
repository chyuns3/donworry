import 'package:flutter/foundation.dart';

import '../logic/recommender.dart';
import '../models/profile.dart';

/// 성향 프로필과 글씨 크기 설정. 설문·결과·추천 목록·상세·내 정보가 함께 쓴다.
class ProfileProvider extends ChangeNotifier {
  Profile? _profile;
  bool _seniorMode = false;

  Profile? get profile => _profile;
  bool get seniorMode => _seniorMode;

  Profile diagnose({required int age, required Map<String, int> scores}) {
    final result = Recommender.diagnose(age: age, scores: scores);
    _profile = Profile(age: age, type: result.type, notes: result.notes);
    if (age >= 65) _seniorMode = true;
    notifyListeners();
    return _profile!;
  }

  void setSeniorMode(bool value) {
    _seniorMode = value;
    notifyListeners();
  }
}
