import 'package:flutter/foundation.dart';

import '../data/local_store.dart';
import '../data/user_data_repository.dart';
import '../models/product.dart';

/// 관심 상품. 상세 화면에서 담고 내 정보 화면에서 본다.
/// 휴대폰에는 상품 id만 저장하고, 상품 목록을 불러온 뒤 restore로 되살린다.
/// 담으면 json-server에 POST /favorites, 빼면 DELETE /favorites/:id로 따라 쓴다.
/// 화면은 휴대폰 저장만으로 바로 바뀌고, 서버 쓰기 결과(true/false)는 Future로 알려 준다.
class FavoriteProvider extends ChangeNotifier {
  FavoriteProvider({this.store, this.remote = const NoUserDataRepository()}) {
    _serverIds.addAll(store?.readFavoriteServerIds() ?? const {});
  }

  /// 휴대폰 저장소 (테스트에서는 null)
  final LocalStore? store;

  /// json-server 쓰기 (예시 데이터 모드·테스트에서는 아무 데도 보내지 않음)
  final UserDataRepository remote;

  final List<Product> _items = [];

  /// 상품 id → 서버(/favorites)의 id
  final Map<String, int> _serverIds = {};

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

  void _save() {
    store?.writeFavoriteIds([for (final p in _items) p.id]);
    store?.writeFavoriteServerIds(_serverIds);
  }

  /// 담기·빼기. 돌려주는 Future는 서버에 쓰기가 됐는지 (화면은 이미 바뀌어 있다).
  Future<bool> toggle(Product product) {
    final adding = !_items.remove(product);
    if (adding) _items.insert(0, product);
    _save();
    notifyListeners();
    return adding ? _post(product) : _delete(product);
  }

  Future<bool> remove(Product product) {
    if (!_items.remove(product)) return Future.value(true);
    _save();
    notifyListeners();
    return _delete(product);
  }

  /// '처음부터 다시 하기': 서버에 담아 둔 것도 지운다 (실패해도 휴대폰은 비운다).
  Future<void> clear() async {
    final ids = _serverIds.values.toList();
    _items.clear();
    _serverIds.clear();
    _save();
    notifyListeners();
    for (final id in ids) {
      try {
        await remote.removeFavorite(id);
      } catch (_) {
        // 서버가 꺼져 있으면 넘어간다
      }
    }
  }

  Future<bool> _post(Product product) async {
    try {
      final id = await remote.addFavorite({
        'productId': product.id,
        'name': product.name,
        'provider': product.provider,
        'addedAt': DateTime.now().toIso8601String(),
      });
      if (id <= 0) return true; // 보내지 않는 모드
      if (!_items.contains(product)) {
        // 저장하는 사이에 이미 뺐으면 서버에서도 바로 지운다
        await remote.removeFavorite(id);
        return true;
      }
      _serverIds[product.id] = id;
      _save();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _delete(Product product) async {
    final id = _serverIds.remove(product.id);
    _save();
    if (id == null) return true;
    try {
      await remote.removeFavorite(id);
      return true;
    } catch (_) {
      return false;
    }
  }
}
