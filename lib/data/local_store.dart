import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// 휴대폰 안에만 저장한다 (서버로 보내지 않음).
/// 앱을 껐다 켜도 진단 결과·관심 상품·보기 설정이 남게 한다.
class LocalStore {
  LocalStore(this._prefs);

  final SharedPreferences _prefs;

  static Future<LocalStore> open() async =>
      LocalStore(await SharedPreferences.getInstance());

  static const _profile = 'profile';
  static const _settings = 'settings';
  static const _favorites = 'favorites';

  /// 진단에 쓴 나이와 설문 점수. 성향은 이 값으로 다시 계산한다 (규칙이 바뀌어도 맞게).
  ({int age, Map<String, int> scores})? readProfile() {
    final raw = _prefs.getString(_profile);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return (
        age: json['age'] as int,
        scores: (json['scores'] as Map<String, dynamic>).cast<String, int>(),
      );
    } catch (_) {
      return null; // 저장 형식이 깨졌으면 처음부터
    }
  }

  Future<void> writeProfile(int age, Map<String, int> scores) =>
      _prefs.setString(_profile, jsonEncode({'age': age, 'scores': scores}));

  Map<String, bool> readSettings() {
    final raw = _prefs.getString(_settings);
    if (raw == null) return const {};
    try {
      return (jsonDecode(raw) as Map<String, dynamic>).cast<String, bool>();
    } catch (_) {
      return const {};
    }
  }

  Future<void> writeSettings(Map<String, bool> settings) =>
      _prefs.setString(_settings, jsonEncode(settings));

  List<String> readFavoriteIds() => _prefs.getStringList(_favorites) ?? const [];

  Future<void> writeFavoriteIds(List<String> ids) =>
      _prefs.setStringList(_favorites, ids);

  /// 내 정보의 '처음부터 다시 하기'
  Future<void> clear() async {
    await _prefs.remove(_profile);
    await _prefs.remove(_settings);
    await _prefs.remove(_favorites);
  }
}
