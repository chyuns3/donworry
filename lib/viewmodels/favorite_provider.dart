import 'package:flutter/foundation.dart';

import '../data/local_store.dart';
import '../models/product.dart';

/// 관심 상품. 상세 화면에서 담고 내 정보 화면에서 본다.
/// 휴대폰에는 상품 id만 저장하고, 상품 목록을 불러온 뒤 restore로 되살린다.
class FavoriteProvider extends ChangeNotifier {
  FavoriteProvider({this.store});

  /// 휴대폰 저장소 (테스트에서는 null)
  final LocalStore? store;
  final List<Product> _items = [];

  List<Product> get items => List.unmodifiable(_items);

  bool contains(Product product) => _items.contains(product);

  /// 저장해 둔 id 순서대로 되살린다. 목록에서 사라진 상품은 건너뛴다.
  void restore(List<Product> all) {
    final ids = store?.readFavoriteIds() ?? const [];
    if (ids.isEmpty || _items.isNotEmpty) return;
    final byId = {for (final p in all) p.id: p};
    _items.addAll(ids.map((id) => byId[id]).whereType<Product>());
    notifyListeners();
  }

  void _save() => store?.writeFavoriteIds([for (final p in _items) p.id]);

  void toggle(Product product) {
    if (!_items.remove(product)) _items.insert(0, product);
    _save();
    notifyListeners();
  }

  void remove(Product product) {
    if (_items.remove(product)) {
      _save();
      notifyListeners();
    }
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}
