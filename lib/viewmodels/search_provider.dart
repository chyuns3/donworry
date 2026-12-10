import 'package:flutter/foundation.dart';

import '../data/local_store.dart';

/// 최근 검색어. 검색 화면에서 쓰고, 휴대폰에만 저장한다 (서버로 보내지 않음).
class SearchProvider extends ChangeNotifier {
  SearchProvider({this.store}) {
    _recent.addAll(store?.readRecentSearches() ?? const []);
  }

  /// 휴대폰 저장소 (테스트에서는 null)
  final LocalStore? store;

  static const maxRecent = 8;

  final List<String> _recent = [];

  /// 새것부터
  List<String> get recent => List.unmodifiable(_recent);

  void _save() => store?.writeRecentSearches(_recent);

  /// 검색어를 맨 앞에 넣는다. 같은 말(띄어쓰기만 다른 것 포함)은 하나만, 8개까지.
  void add(String word) {
    final w = word.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (w.isEmpty) return;
    _recent.removeWhere((r) => r.replaceAll(' ', '') == w.replaceAll(' ', ''));
    _recent.insert(0, w);
    if (_recent.length > maxRecent) _recent.removeRange(maxRecent, _recent.length);
    _save();
    notifyListeners();
  }

  void remove(String word) {
    if (_recent.remove(word)) {
      _save();
      notifyListeners();
    }
  }

  void clear() {
    if (_recent.isEmpty) return;
    _recent.clear();
    _save();
    notifyListeners();
  }
}
