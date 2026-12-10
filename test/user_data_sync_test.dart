import 'dart:convert';

import 'package:donworry/data/mock_products.dart';
import 'package:donworry/data/user_data_repository.dart';
import 'package:donworry/viewmodels/favorite_provider.dart';
import 'package:donworry/viewmodels/profile_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// 어떤 요청을 보냈는지 적어 두는 가짜 서버 쓰기
class FakeUserData implements UserDataRepository {
  final calls = <String>[];
  var nextId = 1;
  bool fail = false;
  bool missing = false;

  Future<void> _maybeFail() async {
    if (fail) throw http.ClientException('서버 꺼짐');
  }

  @override
  Future<int> createProfile(Map<String, Object?> body) async {
    await _maybeFail();
    calls.add('POST /profiles age=${body['age']}');
    return nextId++;
  }

  @override
  Future<void> updateProfile(int id, Map<String, Object?> body) async {
    await _maybeFail();
    if (missing) {
      missing = false;
      throw MissingOnServer('profiles/$id');
    }
    calls.add('PATCH /profiles/$id age=${body['age']}');
  }

  @override
  Future<void> deleteProfile(int id) async {
    await _maybeFail();
    calls.add('DELETE /profiles/$id');
  }

  @override
  Future<int> addFavorite(Map<String, Object?> body) async {
    await _maybeFail();
    calls.add('POST /favorites ${body['productId']}');
    return nextId++;
  }

  @override
  Future<void> removeFavorite(int id) async {
    await _maybeFail();
    calls.add('DELETE /favorites/$id');
  }
}

const scores = {'purpose': 1, 'period': 1, 'loss': 1, 'experience': 1, 'emergency': 2, 'share': 1};

void main() {
  group('진단 결과: 처음은 POST, 다시 진단하면 PATCH', () {
    test('POST → PATCH → 처음부터 다시 하기면 DELETE', () async {
      final fake = FakeUserData();
      final profile = ProfileProvider(remote: fake);

      profile.diagnose(age: 25, scores: scores);
      expect(await profile.serverSave, isTrue);
      profile.diagnose(age: 26, scores: scores);
      expect(await profile.serverSave, isTrue);
      await profile.reset();

      expect(fake.calls, [
        'POST /profiles age=25',
        'PATCH /profiles/1 age=26',
        'DELETE /profiles/1',
      ]);
    });

    test('서버에서 지워졌으면(db.json을 새로 만든 경우) 다시 POST', () async {
      final fake = FakeUserData();
      final profile = ProfileProvider(remote: fake);
      profile.diagnose(age: 25, scores: scores);
      await profile.serverSave;
      fake.missing = true;
      profile.diagnose(age: 30, scores: scores);
      expect(await profile.serverSave, isTrue);
      expect(fake.calls.last, 'POST /profiles age=30');
    });

    test('서버가 꺼져 있어도 진단은 되고, 실패만 알린다', () async {
      final fake = FakeUserData()..fail = true;
      final profile = ProfileProvider(remote: fake);
      final result = profile.diagnose(age: 25, scores: scores);
      expect(result.age, 25);
      expect(profile.profile, isNotNull);
      expect(await profile.serverSave, isFalse);
    });
  });

  group('관심 상품: 담으면 POST, 빼면 DELETE', () {
    final d1 = mockProducts.firstWhere((p) => p.id == 'd1');

    test('담기 → 빼기', () async {
      final fake = FakeUserData();
      final favorites = FavoriteProvider(remote: fake);
      expect(await favorites.toggle(d1), isTrue);
      expect(favorites.contains(d1), isTrue);
      expect(await favorites.toggle(d1), isTrue);
      expect(favorites.contains(d1), isFalse);
      expect(fake.calls, ['POST /favorites d1', 'DELETE /favorites/1']);
    });

    test('저장하는 사이에 빼면 서버에서도 지워서 찌꺼기가 남지 않는다', () async {
      final fake = FakeUserData();
      final favorites = FavoriteProvider(remote: fake);
      final adding = favorites.toggle(d1); // POST가 끝나기 전에
      await favorites.toggle(d1); // 바로 뺀다
      await adding;
      expect(fake.calls, ['POST /favorites d1', 'DELETE /favorites/1']);
      expect(favorites.items, isEmpty);
    });

    test('서버가 꺼져 있어도 휴대폰에는 담기고, 실패만 알린다', () async {
      final fake = FakeUserData()..fail = true;
      final favorites = FavoriteProvider(remote: fake);
      expect(await favorites.toggle(d1), isFalse);
      expect(favorites.contains(d1), isTrue);
    });
  });

  group('JsonServerUserDataRepository가 보내는 요청', () {
    test('POST는 JSON 본문을 보내고 서버가 준 id를 돌려준다', () async {
      late http.Request sent;
      final repo = JsonServerUserDataRepository(
        baseUrl: 'http://test',
        client: MockClient((req) async {
          sent = req;
          return http.Response(jsonEncode({...jsonDecode(req.body) as Map, 'id': 7}), 201);
        }),
      );
      final id = await repo.addFavorite({'productId': 'd1'});
      expect(id, 7);
      expect(sent.method, 'POST');
      expect(sent.url.toString(), 'http://test/favorites');
      expect(jsonDecode(sent.body), {'productId': 'd1'});
    });

    test('PATCH 대상이 없으면(404) MissingOnServer', () async {
      final repo = JsonServerUserDataRepository(
        baseUrl: 'http://test',
        client: MockClient((req) async {
          expect(req.method, 'PATCH');
          expect(req.url.path, '/profiles/3');
          return http.Response('{}', 404);
        }),
      );
      expect(repo.updateProfile(3, {'age': 30}), throwsA(isA<MissingOnServer>()));
    });

    test('이미 없는 것을 DELETE하면(404) 지운 것으로 본다', () async {
      final repo = JsonServerUserDataRepository(
        baseUrl: 'http://test',
        client: MockClient((_) async => http.Response('{}', 404)),
      );
      await repo.removeFavorite(9);
      await repo.deleteProfile(9);
    });

    test('서버 오류(500)는 예외', () async {
      final repo = JsonServerUserDataRepository(
        baseUrl: 'http://test',
        client: MockClient((_) async => http.Response('', 500)),
      );
      expect(repo.createProfile({'age': 30}), throwsA(isA<http.ClientException>()));
    });
  });
}
