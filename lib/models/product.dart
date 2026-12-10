enum ProductKind {
  deposit('예금', '예금 · 한 번에 맡기기'),
  parking('파킹통장', '파킹통장 · 언제든 넣고 빼기'),
  savings('적금', '적금 · 매달 모으기'),
  bond('채권형', '나라에 빌려주는 투자'),
  etf('ETF', '여러 회사에 나눠 투자'),
  stock('주식', '회사 한 곳에 투자'),
  crypto('코인', '코인');

  const ProductKind(this.label, this.easyLabel);

  final String label;

  /// 쉬운 말로 보기에서 쓰는 이름
  final String easyLabel;

  /// 원금이 보장되는 예금·적금·파킹통장인가 (예금자보호, 이자에 세금)
  bool get isSaving => this == deposit || this == savings || this == parking;
}

/// 어느 날의 금리 기록 (연 %, 세전 최고 금리). 날짜는 'YYYY-MM-DD'.
class RatePoint {
  const RatePoint(this.date, this.rate);

  final String date;
  final double rate;

  DateTime get day => DateTime.parse(date);

  factory RatePoint.fromJson(Map<String, dynamic> json) =>
      RatePoint(json['date'] as String, (json['rate'] as num).toDouble());
}

/// 시중 평균 금리 (한국은행 ECOS, 월별). 상품 금리와 같은 차트에 회색 점선으로 그린다.
class MarketRate {
  const MarketRate({required this.label, required this.source, required this.points});

  final String label;
  final String source;
  final List<RatePoint> points;

  factory MarketRate.fromJson(Map<String, dynamic> json) => MarketRate(
        label: json['label'] as String? ?? '시중 평균',
        source: json['source'] as String? ?? '',
        points: [
          for (final p in json['points'] as List<dynamic>? ?? const [])
            RatePoint.fromJson(p as Map<String, dynamic>),
        ],
      );
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.provider,
    this.providerCode,
    this.providerColor,
    required this.kind,
    required this.risk,
    required this.rate,
    this.baseRate,
    required this.summary,
    this.months = 12,
    this.minAge,
    this.maxAge,
    this.taxFreeEligible = false,
    this.maxMonthly,
    this.conditions = const [],
    this.rateHistory = const [],
    this.market,
    this.saleLimits = const [],
    this.onePerPerson = false,
    this.firstCustomerOnly = false,
    this.firstCustomerBonus = false,
    this.rateUpTo,
    this.isExample = false,
  });

  final String id;
  final String name;
  final String provider;

  /// 금감원 금융회사 코드. 로고 그림(assets/logos/<코드>.png) 이름으로 쓴다. 예시 상품은 없음.
  final String? providerCode;

  /// 금융회사 대표 색 '#RRGGBB' (로고에서 뽑음). 로고가 없을 때 글자 아이콘 바탕색.
  final String? providerColor;
  final ProductKind kind;

  /// 위험 등급 1(매우 낮음) ~ 5(매우 높음)
  final int risk;

  /// 예금·적금: 최고 금리(연 %, 세전) / 투자 상품: 과거 평균 기대 수익률(연 %), 0이면 예측 불가
  final double rate;

  /// 예금·적금: 우대 조건 없이 받는 기본 금리(연 %, 세전). 없으면 rate와 같다고 본다.
  final double? baseRate;

  /// 우대 조건을 모두 채우면 더 받는 금리 (%p). 없으면 0.
  double get bonusRate {
    final base = baseRate;
    if (base == null || base >= rate) return 0;
    return double.parse((rate - base).toStringAsFixed(2));
  }

  final String summary;
  final int months;
  final int? minAge;
  final int? maxAge;

  /// 비과세종합저축으로 가입할 수 있는가 (만 65세 이상)
  final bool taxFreeEligible;

  /// 적금에 한 달에 넣을 수 있는 최대 금액 (없으면 제한 없음)
  final int? maxMonthly;
  final List<String> conditions;

  /// 지금까지 기록한 금리 (오래된 것부터). finlife는 지난 금리를 주지 않아서
  /// npm run data를 실행할 때마다 쌓는다 (tools/finlife/rate_history.json).
  final List<RatePoint> rateHistory;

  /// 비교할 시중 평균 금리 (없으면 null)
  final MarketRate? market;

  /// 판매 기간·수량 한정 문구 (예: '판매기간: 26.10.23 ~ 27.02.16')
  final List<String> saleLimits;

  /// 한 사람에 한 계좌만
  final bool onePerPerson;

  /// 이 은행과 처음 거래하는(또는 오래 거래가 없던) 사람만 가입할 수 있다
  final bool firstCustomerOnly;

  /// 처음 거래하면 우대금리를 준다
  final bool firstCustomerBonus;

  /// 파킹통장: 이 금액까지만 이 금리 (넘는 돈은 금리가 낮다). 없으면 한도 없음
  final int? rateUpTo;

  /// 실제 자료가 아닌 예시 상품 (파킹통장·투자 상품은 금감원 API가 없어 예시)
  final bool isExample;

  /// 예금자보호: 은행·저축은행 예금과 적금은 한 곳에 1억 원까지 (2025년 9월부터).
  /// 채권·ETF·주식·코인은 보호하지 않는다.
  bool get depositProtected => kind.isSaving;

  /// json-server 연결 때 쓴다 (db.json의 products)
  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id'].toString(),
        name: json['name'] as String,
        provider: json['provider'] as String,
        providerCode: json['providerCode'] as String?,
        providerColor: json['providerColor'] as String?,
        kind: ProductKind.values.byName(json['kind'] as String),
        risk: json['risk'] as int,
        rate: (json['rate'] as num).toDouble(),
        baseRate: (json['baseRate'] as num?)?.toDouble(),
        summary: json['summary'] as String? ?? '',
        months: json['months'] as int? ?? 12,
        minAge: json['minAge'] as int?,
        maxAge: json['maxAge'] as int?,
        taxFreeEligible: json['taxFreeEligible'] as bool? ?? false,
        maxMonthly: json['maxMonthly'] as int?,
        conditions:
            (json['conditions'] as List<dynamic>?)?.cast<String>() ?? const [],
        rateHistory: [
          for (final point in json['rateHistory'] as List<dynamic>? ?? const [])
            RatePoint.fromJson(point as Map<String, dynamic>),
        ],
        saleLimits:
            (json['saleLimits'] as List<dynamic>?)?.cast<String>() ?? const [],
        onePerPerson: json['onePerPerson'] as bool? ?? false,
        firstCustomerOnly: json['firstCustomerOnly'] as bool? ?? false,
        firstCustomerBonus: json['firstCustomerBonus'] as bool? ?? false,
        rateUpTo: json['rateUpTo'] as int?,
        isExample: json['example'] as bool? ?? false,
        market: json['market'] == null
            ? null
            : MarketRate.fromJson(json['market'] as Map<String, dynamic>),
      );

  @override
  bool operator ==(Object other) => other is Product && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
