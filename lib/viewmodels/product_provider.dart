import 'package:flutter/foundation.dart';

import '../data/product_repository.dart';
import '../models/market_stats.dart';
import '../models/product.dart';

class ProductProvider extends ChangeNotifier {
  ProductProvider(this._repository) {
    _future = _repository.fetchProducts();
  }

  ProductRepository _repository;

  /// 서버에 연결하지 못했을 때 '예시 데이터로 보기'
  bool get usingSample => _repository is MockProductRepository;

  void useSample() {
    _repository = MockProductRepository();
    _stats = null;
    reload();
  }
  late Future<List<Product>> _future;

  /// 추천 목록 화면의 FutureBuilder가 이 Future로 로딩·오류·빈·데이터를 보여 준다.
  Future<List<Product>> get future => _future;

  DateTime get asOf => _repository.asOf;
  bool get isSample => _repository.isSample;
  String get source => _repository.source;

  Future<MarketStats?>? _stats;

  /// 통계 화면이 쓴다. 처음 열 때 한 번 받고, reloadStats로 다시 받는다.
  Future<MarketStats?> get stats => _stats ??= _repository.fetchStats();

  void reloadStats() {
    _stats = _repository.fetchStats();
    notifyListeners();
  }

  void reload() {
    _future = _repository.fetchProducts();
    notifyListeners();
  }
}
