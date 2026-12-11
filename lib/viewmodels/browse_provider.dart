import 'package:flutter/foundation.dart';

import '../data/local_store.dart';
import '../logic/browse.dart';
import '../models/profile.dart';

/// 추천 목록에서 고른 분류와 순서. 앱을 다시 열어도 그대로 남게 휴대폰에 저장한다.
/// 다시 진단해서 성향이나 비상금 답이 바뀌면 설문으로 정하는 처음 선택(Browse.defaults)으로 돌아간다.
/// '전체보기'는 저장하지 않는다: 성향보다 위험한 상품이 앱을 열자마자 보이지 않게 (적합성 원칙).
class BrowseProvider extends ChangeNotifier {
  BrowseProvider({this.store});

  /// 휴대폰 저장소 (테스트에서는 null)
  final LocalStore? store;

  String? _for;
  Set<ProductFilter> _filters = {};
  ProductSort _sort = ProductSort.recommend;

  Set<ProductFilter> get filters => _filters;
  ProductSort get sort => _sort;

  /// 이 선택이 어떤 진단 답에 맞춘 것인지
  static String keyOf(Profile p) => '${p.type.name}|${p.emergency}';

  /// 목록을 그리기 전에 부른다. 저장한 선택이 지금 진단 답의 것이면 되살리고, 아니면 처음 선택으로.
  void syncTo(Profile profile) {
    final key = keyOf(profile);
    if (_for == key) return;
    _for = key;
    final saved = store?.readBrowse();
    if (saved != null && saved['for'] == key) {
      _filters = {
        for (final name in (saved['filters'] as List<dynamic>? ?? const []))
          ...ProductFilter.values.where((f) => f.name == name),
      };
      _sort = ProductSort.values.firstWhere(
        (s) => s.name == saved['sort'],
        orElse: () => ProductSort.recommend,
      );
    } else {
      _filters = Browse.defaults(profile);
      _sort = ProductSort.recommend;
    }
  }

  void _save() {
    store?.writeBrowse({
      'for': _for,
      'filters': [for (final f in _filters) f.name],
      'sort': _sort.name,
    });
    notifyListeners();
  }

  void setFilters(Set<ProductFilter> value) {
    _filters = value;
    _save();
  }

  void setSort(ProductSort value) {
    if (_sort == value) return;
    _sort = value;
    _save();
  }

  /// 설문으로 정하는 처음 선택으로
  void reset(Profile profile) {
    _filters = Browse.defaults(profile);
    _sort = ProductSort.recommend;
    _for = keyOf(profile);
    _save();
  }

  /// 내 정보의 '처음부터 다시 하기'
  void clear() {
    _for = null;
    _filters = {};
    _sort = ProductSort.recommend;
  }
}
