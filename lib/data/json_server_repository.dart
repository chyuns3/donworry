import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/market_stats.dart';
import '../models/product.dart';
import 'product_repository.dart';

/// json-server(db.json)에서 상품을 받는다.
/// db.json은 tools/finlife/fetch.mjs가 금융감독원 finlife 자료로 만든다.
/// 앱은 finlife를 직접 부르지 않는다 (인증키를 앱에 넣지 않기 위해).
class JsonServerProductRepository implements ProductRepository {
  JsonServerProductRepository({
    String? baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 6),
  })  : baseUrl = baseUrl ?? defaultBaseUrl,
        _client = client ?? http.Client();

  /// --dart-define=API_BASE=http://192.168.0.10:3000 처럼 바꿀 수 있다.
  /// 기본: 웹은 이 컴퓨터(localhost), 안드로이드 에뮬레이터는 10.0.2.2(에뮬레이터에서 본 이 컴퓨터).
  static String get defaultBaseUrl {
    const fromDefine = String.fromEnvironment('API_BASE');
    if (fromDefine.isNotEmpty) return fromDefine;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  final String baseUrl;
  final http.Client _client;
  final Duration timeout;

  DateTime _asOf = DateTime.now();
  bool _isSample = false;
  String _source = '';

  @override
  DateTime get asOf => _asOf;

  @override
  bool get isSample => _isSample;

  /// 화면 아래 출처 표시 (예: 금융감독원 금융상품통합비교공시)
  @override
  String get source => _source;

  Future<dynamic> _get(String path) async {
    final res = await _client.get(Uri.parse('$baseUrl/$path')).timeout(timeout);
    if (res.statusCode != 200) {
      throw http.ClientException('HTTP ${res.statusCode}', res.request?.url);
    }
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  @override
  Future<List<Product>> fetchProducts() async {
    final meta = await _get('meta') as Map<String, dynamic>;
    _asOf = DateTime.tryParse(meta['asOf'] as String? ?? '') ?? DateTime.now();
    _isSample = meta['sample'] as bool? ?? false;
    _source = meta['source'] as String? ?? '';
    final list = await _get('products') as List<dynamic>;
    return list
        .map((e) => Product.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  /// GET /stats. db.json을 통계 없이 만들었으면(404) null.
  @override
  Future<MarketStats?> fetchStats() async {
    final res = await _client.get(Uri.parse('$baseUrl/stats')).timeout(timeout);
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) {
      throw http.ClientException('HTTP ${res.statusCode}', res.request?.url);
    }
    final json = jsonDecode(utf8.decode(res.bodyBytes));
    return json is Map<String, dynamic> && json.isNotEmpty ? MarketStats.fromJson(json) : null;
  }
}
