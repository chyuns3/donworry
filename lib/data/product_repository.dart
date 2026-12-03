import '../models/product.dart';
import 'mock_products.dart';

/// 화면 → ViewModel → Repository → (지금은 예시 데이터, 나중에 json-server)
abstract class ProductRepository {
  Future<List<Product>> fetchProducts();
}

/// API 연결 전 임시 구현. 로딩 상태가 보이도록 조금 기다렸다가 돌려준다.
class MockProductRepository implements ProductRepository {
  MockProductRepository({this.delay = const Duration(milliseconds: 700)});

  final Duration delay;

  @override
  Future<List<Product>> fetchProducts() async {
    await Future<void>.delayed(delay);
    return mockProducts;
  }
}
