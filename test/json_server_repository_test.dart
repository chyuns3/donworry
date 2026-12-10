import 'dart:convert';

import 'package:donworry/data/json_server_repository.dart';
import 'package:donworry/models/product.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// json-server가 db.json을 돌려주는 모습을 흉내 낸다 (tools/finlife/fetch.mjs가 만드는 형태).
MockClient server({int status = 200}) => MockClient((request) async {
      if (status != 200) return http.Response('', status);
      final body = switch (request.url.path) {
        '/meta' => {
            'asOf': '2026-12-10',
            'sample': false,
            'source': '금융감독원 금융상품통합비교공시 (금융상품한눈에)',
          },
        '/products' => [
            {
              'id': 'd-0010001-A1',
              'name': '가나 정기예금',
              'provider': '가나은행',
              'kind': 'deposit',
              'risk': 1,
              'rate': 3.4,
              'summary': '12개월 동안 맡기면 만기에 이자를 받아요',
              'months': 12,
              'minAge': null,
              'maxAge': null,
              'taxFreeEligible': true,
              'maxMonthly': null,
              'conditions': ['우대 조건을 모두 채웠을 때 금리예요. 기본 금리는 연 2.9%예요'],
            },
            {
              'id': 's-0010002-B1',
              'name': '청년 적금',
              'provider': '다라은행',
              'kind': 'savings',
              'risk': 1,
              'rate': 4.5,
              'summary': '12개월 동안 매달 같은 금액을 넣어요',
              'months': 12,
              'minAge': 19,
              'maxAge': 34,
              'taxFreeEligible': true,
              'maxMonthly': 500000,
              'conditions': [],
            },
          ],
        _ => null,
      };
      if (body == null) return http.Response('Not Found', 404);
      return http.Response.bytes(utf8.encode(jsonEncode(body)), 200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    });

void main() {
  test('json-server에서 상품과 기준일·출처를 받는다', () async {
    final repo = JsonServerProductRepository(
      baseUrl: 'http://localhost:3000',
      client: server(),
    );
    final products = await repo.fetchProducts();

    expect(products, hasLength(2));
    expect(products.first.kind, ProductKind.deposit);
    expect(products.last.maxAge, 34);
    expect(products.last.maxMonthly, 500000);
    expect(repo.asOf, DateTime(2026, 12, 10));
    expect(repo.isSample, isFalse);
    expect(repo.source, contains('금융감독원'));
  });

  test('서버가 응답하지 않으면 오류를 내서 화면이 오류 상태를 보이게 한다', () async {
    final repo = JsonServerProductRepository(
      baseUrl: 'http://localhost:3000',
      client: server(status: 500),
    );
    await expectLater(repo.fetchProducts(), throwsA(isA<http.ClientException>()));
  });
}
