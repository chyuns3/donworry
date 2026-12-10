import 'dart:convert';

import 'package:http/http.dart' as http;

import 'json_server_repository.dart';

/// 진단 결과와 관심 상품을 json-server에도 쓴다 (스타터 필수 요소 7번: json-server 읽기·쓰기).
/// 휴대폰 저장(LocalStore)이 먼저이고, 서버 쓰기는 그 뒤에 따라간다.
/// 그래서 서버가 꺼져 있어도 앱은 그대로 동작하고, 실패는 화면에 알리기만 한다.
///
///   진단(처음)     → POST   /profiles
///   다시 진단      → PATCH  /profiles/:id
///   관심 상품 담기 → POST   /favorites
///   관심 상품 빼기 → DELETE /favorites/:id
///
/// 이름·연락처 같은 개인정보는 보내지 않는다 (나이·설문 점수·성향만).
abstract class UserDataRepository {
  /// 새 프로필을 만들고 서버가 준 id를 돌려준다.
  Future<int> createProfile(Map<String, Object?> body);

  /// 있는 프로필의 일부만 고친다. 서버에 그 id가 없으면 [MissingOnServer].
  Future<void> updateProfile(int id, Map<String, Object?> body);

  Future<void> deleteProfile(int id);

  /// 관심 상품을 하나 담고 서버가 준 id를 돌려준다.
  Future<int> addFavorite(Map<String, Object?> body);

  Future<void> removeFavorite(int id);
}

/// 서버에 그 id가 없을 때 (db.json을 새로 만들었거나 지웠을 때)
class MissingOnServer implements Exception {
  const MissingOnServer(this.path);

  final String path;

  @override
  String toString() => 'MissingOnServer($path)';
}

/// 예시 데이터 모드·테스트: 아무 데도 보내지 않는다.
class NoUserDataRepository implements UserDataRepository {
  const NoUserDataRepository();

  @override
  Future<int> createProfile(Map<String, Object?> body) async => 0;

  @override
  Future<void> updateProfile(int id, Map<String, Object?> body) async {}

  @override
  Future<void> deleteProfile(int id) async {}

  @override
  Future<int> addFavorite(Map<String, Object?> body) async => 0;

  @override
  Future<void> removeFavorite(int id) async {}
}

class JsonServerUserDataRepository implements UserDataRepository {
  JsonServerUserDataRepository({
    String? baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 6),
  })  : baseUrl = baseUrl ?? JsonServerProductRepository.defaultBaseUrl,
        _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;
  final Duration timeout;

  static const _json = {'Content-Type': 'application/json; charset=utf-8'};

  Uri _uri(String path) => Uri.parse('$baseUrl/$path');

  void _check(http.Response res, String path) {
    if (res.statusCode == 404) throw MissingOnServer(path);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw http.ClientException('HTTP ${res.statusCode}', res.request?.url);
    }
  }

  Future<int> _post(String path, Map<String, Object?> body) async {
    final res = await _client
        .post(_uri(path), headers: _json, body: jsonEncode(body))
        .timeout(timeout);
    _check(res, path);
    final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    return (json['id'] as num).toInt();
  }

  @override
  Future<int> createProfile(Map<String, Object?> body) => _post('profiles', body);

  @override
  Future<void> updateProfile(int id, Map<String, Object?> body) async {
    final path = 'profiles/$id';
    final res = await _client
        .patch(_uri(path), headers: _json, body: jsonEncode(body))
        .timeout(timeout);
    _check(res, path);
  }

  @override
  Future<void> deleteProfile(int id) async {
    final path = 'profiles/$id';
    final res = await _client.delete(_uri(path)).timeout(timeout);
    if (res.statusCode == 404) return; // 이미 없으면 지운 것과 같다
    _check(res, path);
  }

  @override
  Future<int> addFavorite(Map<String, Object?> body) => _post('favorites', body);

  @override
  Future<void> removeFavorite(int id) async {
    final path = 'favorites/$id';
    final res = await _client.delete(_uri(path)).timeout(timeout);
    if (res.statusCode == 404) return;
    _check(res, path);
  }
}
