import '../models/product.dart';
import '../models/profile.dart';
import 'money_steps.dart';
import 'recommender.dart';

/// 추천 목록에서 고르는 분류: 예금 · 적금 · 입출금(파킹통장) · 고위험(원금을 잃을 수 있는 투자 상품)
enum ProductFilter {
  deposit('예금', '예금'),
  savings('적금', '적금'),
  parking('입출금', '언제든 꺼내는 통장'),
  invest('고위험', '돈이 줄 수 있는 상품');

  const ProductFilter(this.label, this.easyLabel);

  final String label;
  final String easyLabel;

  static ProductFilter of(Product p) => switch (p.kind) {
        ProductKind.deposit => deposit,
        ProductKind.savings => savings,
        ProductKind.parking => parking,
        _ => invest,
      };
}

/// 목록 순서. 추천순은 성향·금리 상승을 함께 본 순서, 나머지는 금리만 본다.
/// 우대 조건을 다 채우기 어려운 사람에게는 기본 금리순이 더 쓸모 있다.
enum ProductSort {
  recommend('추천순', '나에게 맞는 순'),
  maxRate('최대 금리순', '이자 많이 주는 순'),
  baseRate('기본 금리순', '조건 없이 주는 이자 순');

  const ProductSort(this.label, this.easyLabel);

  final String label;
  final String easyLabel;

  /// 기본 금리: 우대 금리를 뺀 금리 (기본 금리가 따로 없는 상품은 금리 그대로)
  static double baseOf(Product p) => p.baseRate ?? p.rate;

  int compare(Product a, Product b, Profile profile) => switch (this) {
        recommend => Recommender.compare(a, b, profile),
        maxRate => _desc(a.rate, b.rate, a, b),
        baseRate => _desc(baseOf(a), baseOf(b), a, b),
      };

  static int _desc(double x, double y, Product a, Product b) {
    final c = y.compareTo(x);
    return c != 0 ? c : a.name.compareTo(b.name);
  }
}

/// 분류별 보기와 검색. 화면과 떼어 단위 테스트로 판정한다.
class Browse {
  Browse._();

  /// 설문으로 정하는 처음 선택:
  /// - 예금·적금은 늘
  /// - 입출금은 비상금이 석 달 치가 안 될 때 (돈 모으는 순서 1단계)
  /// - 고위험(투자)은 성향의 추천 비율에 투자 상품이 있을 때 (안정추구형부터)
  static Set<ProductFilter> defaults(Profile profile) => {
        ProductFilter.deposit,
        ProductFilter.savings,
        if (profile.emergency != null && MoneySteps.current(profile) == 0)
          ProductFilter.parking,
        if (profile.type.level >= 2) ProductFilter.invest,
      };

  /// 고른 분류의 상품을 추천 순서로.
  /// [showAll](전체보기)이 아니면 성향보다 위험한 상품은 빼고(적합성 원칙),
  /// 전체보기면 맞는 상품 뒤에 '내 성향보다 위험해요' 상품을 붙인다.
  /// 파킹통장은 입출금만 고르거나 전체보기일 때가 아니면 3개까지만 (목록 맨 위가 길어지지 않게).
  static List<Product> list(
    List<Product> all,
    Profile profile,
    Set<ProductFilter> filters, {
    bool showAll = false,
    ProductSort sort = ProductSort.recommend,
  }) {
    final kinds = showAll ? ProductFilter.values.toSet() : filters;
    final picked = all
        .where((p) => Recommender.canJoin(p, profile.age))
        .where((p) => kinds.contains(ProductFilter.of(p)))
        .toList();
    final fits = picked.where((p) => !Recommender.aboveProfile(p, profile)).toList()
      ..sort((a, b) => sort.compare(a, b, profile));
    final above = showAll
        ? (picked.where((p) => Recommender.aboveProfile(p, profile)).toList()
          ..sort((a, b) {
            if (sort != ProductSort.recommend) return sort.compare(a, b, profile);
            final byRisk = a.risk.compareTo(b.risk);
            return byRisk != 0 ? byRisk : b.rate.compareTo(a.rate);
          }))
        : <Product>[];
    final capParking =
        !showAll && !(kinds.length == 1 && kinds.contains(ProductFilter.parking));
    if (capParking) {
      var n = 0;
      fits.removeWhere(
          (p) => p.kind == ProductKind.parking && ++n > Recommender.maxParking);
    }
    // 화면에서 묶음 제목이 한 번씩만 나오게: 파킹통장 → (예금·적금 / 투자 중 추천 순서에서 먼저 나온 쪽) → 성향보다 위험
    final parking = fits.where((p) => p.kind == ProductKind.parking);
    final savings = fits.where((p) => p.kind.isSaving && p.kind != ProductKind.parking);
    final invests = fits.where((p) => !p.kind.isSaving);
    final rest = fits.where((p) => p.kind != ProductKind.parking);
    // 금리순에서는 예금·적금을 먼저 (투자 상품의 기대 수익률은 약속된 금리가 아니어서)
    final savingsFirst =
        sort != ProductSort.recommend || rest.isEmpty || rest.first.kind.isSaving;
    return [
      ...parking,
      if (savingsFirst) ...[...savings, ...invests] else ...[...invests, ...savings],
      ...above,
    ];
  }

  /// 목록의 묶음 (화면에서 묶음 제목을 붙일 때)
  static String section(Product p, Profile profile) {
    if (Recommender.aboveProfile(p, profile)) return 'above';
    if (p.kind == ProductKind.parking) return 'parking';
    return p.kind.isSaving ? 'saving' : 'invest';
  }

  /// 상품 종류를 부르는 여러 말 (검색에 쓴다)
  static const kindWords = <ProductKind, List<String>>{
    ProductKind.deposit: ['예금', '정기예금'],
    ProductKind.savings: ['적금', '정기적금'],
    ProductKind.parking: ['입출금', '입출금통장', '파킹', '파킹통장', '통장', '수시입출금', '비상금'],
    ProductKind.bond: ['채권', '국채', '고위험', '투자'],
    ProductKind.etf: ['etf', '펀드', '지수', '고위험', '투자'],
    ProductKind.stock: ['주식', '고위험', '투자'],
    ProductKind.crypto: ['코인', '가상자산', '가상화폐', '비트코인', '고위험', '투자'],
  };

  /// 띄어쓰기·대소문자·괄호를 무시하고 비교한다 ('KB 국민' = 'kb국민').
  static String normalize(String s) => s
      .toLowerCase()
      .replaceAll(String.fromCharCode(0x2060), '')
      .replaceAll(RegExp(r'[\s·\-_()\[\]/.,]'), '');

  /// 검색: 은행 이름, 상품 종류('적금', '파킹', '코인'), 상품 이름.
  /// 낱말을 여러 개 쓰면 모두 맞는 상품만 ('카카오 적금').
  /// 순서: 내 성향에 맞는 상품(추천 순서) → 성향보다 위험한 상품 → 나이 때문에 가입할 수 없는 상품.
  static List<Product> search(List<Product> all, String query, Profile? profile) {
    final tokens = query
        .split(RegExp(r'\s+'))
        .map(normalize)
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.isEmpty) return const [];

    bool matches(Product p) {
      final name = normalize(p.name);
      final provider = normalize(p.provider);
      final words = [
        normalize(p.kind.label),
        ...?kindWords[p.kind],
      ];
      return tokens.every((t) =>
          name.contains(t) ||
          provider.contains(t) ||
          words.any((w) => w.contains(t)));
    }

    final found = all.where(matches).toList();
    if (profile == null) return found;
    int group(Product p) {
      if (!Recommender.canJoin(p, profile.age)) return 2;
      return Recommender.aboveProfile(p, profile) ? 1 : 0;
    }

    found.sort((a, b) {
      final byGroup = group(a).compareTo(group(b));
      if (byGroup != 0) return byGroup;
      return Recommender.compare(a, b, profile);
    });
    return found;
  }
}
