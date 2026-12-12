import '../models/market_stats.dart';
import '../models/product.dart';
import 'mock_products.dart';

/// 화면 → ViewModel → Repository → json-server(db.json) 또는 예시 데이터
abstract class ProductRepository {
  Future<List<Product>> fetchProducts();

  /// 금리 기준일. 화면에 "○월 ○일 기준"으로 보여 준다.
  DateTime get asOf;

  /// 예시 데이터인지 (true면 화면에 '예시 금리'라고 함께 적는다)
  bool get isSample;

  /// 자료 출처 (예시 데이터면 빈 글)
  String get source => '';

  /// 돈워리 자체 통계. 없으면 null (예시 데이터에는 없다).
  Future<MarketStats?> fetchStats();
}

/// API 연결 전 임시 구현. 로딩 상태가 보이도록 조금 기다렸다가 돌려준다.
class MockProductRepository implements ProductRepository {
  MockProductRepository({this.delay = const Duration(milliseconds: 700)});

  final Duration delay;

  @override
  DateTime get asOf => mockProductsAsOf;

  @override
  bool get isSample => true;

  @override
  String get source => '';

  @override
  Future<List<Product>> fetchProducts() async {
    await Future<void>.delayed(delay);
    return mockProducts;
  }

  /// 예시 데이터는 몇 개뿐이라 통계를 내지 않는다.
  @override
  Future<MarketStats?> fetchStats() async {
    await Future<void>.delayed(delay);
    return null;
  }
}
