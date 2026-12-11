import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// 휴대폰에 저장한다. 앱을 껐다 켜도 진단 결과·관심 상품·보기 설정이 남게 한다.
/// 진단 결과와 관심 상품은 json-server에도 따라 쓰고(UserDataRepository), 서버가 준 id만 여기 기억한다.
class LocalStore {
  LocalStore(this._prefs);

  final SharedPreferences _prefs;

  static Future<LocalStore> open() async =>
      LocalStore(await SharedPreferences.getInstance());

  static const _profile = 'profile';
  static const _settings = 'settings';
  static const _favorites = 'favorites';
  static const _profileServerId = 'profileServerId';
  static const _favoriteServerIds = 'favoriteServerIds';
  static const _recentSearches = 'recentSearches';
  static const _browse = 'browse';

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

  /// json-server /profiles에서 받은 id (처음 진단 전에는 null)
  int? readProfileServerId() => _prefs.getInt(_profileServerId);

  Future<void> writeProfileServerId(int? id) => id == null
      ? _prefs.remove(_profileServerId)
      : _prefs.setInt(_profileServerId, id);

  /// 상품 id → json-server /favorites id
  Map<String, int> readFavoriteServerIds() {
    final raw = _prefs.getString(_favoriteServerIds);
    if (raw == null) return {};
    try {
      return (jsonDecode(raw) as Map<String, dynamic>).cast<String, int>();
    } catch (_) {
      return {};
    }
  }

  Future<void> writeFavoriteServerIds(Map<String, int> ids) =>
      _prefs.setString(_favoriteServerIds, jsonEncode(ids));

  /// 최근 검색어 (새것부터)
  List<String> readRecentSearches() =>
      _prefs.getStringList(_recentSearches) ?? const [];

  Future<void> writeRecentSearches(List<String> words) =>
      _prefs.setStringList(_recentSearches, words);

  /// 추천 목록에서 고른 분류와 순서 ({for, filters, sort})
  Map<String, dynamic>? readBrowse() {
    final raw = _prefs.getString(_browse);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> writeBrowse(Map<String, dynamic> value) =>
      _prefs.setString(_browse, jsonEncode(value));

  /// 내 정보의 '처음부터 다시 하기'
  Future<void> clear() async {
    await _prefs.remove(_profile);
    await _prefs.remove(_settings);
    await _prefs.remove(_favorites);
    await _prefs.remove(_profileServerId);
    await _prefs.remove(_favoriteServerIds);
    await _prefs.remove(_recentSearches);
    await _prefs.remove(_browse);
  }
}
