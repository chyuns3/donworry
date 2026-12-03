import 'package:flutter/foundation.dart';

import '../models/product.dart';

/// 관심 상품. 상세 화면에서 담고 내 정보 화면에서 본다.
/// (나중에 json-server POST /favorites 로 저장)
class FavoriteProvider extends ChangeNotifier {
  final List<Product> _items = [];

  List<Product> get items => List.unmodifiable(_items);

  bool contains(Product product) => _items.contains(product);

  void toggle(Product product) {
    if (!_items.remove(product)) _items.insert(0, product);
    notifyListeners();
  }

  void remove(Product product) {
    if (_items.remove(product)) notifyListeners();
  }
}
