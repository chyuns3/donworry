/// 돈워리 자체 통계 (db.json의 stats).
/// tools/finlife/stats.mjs가 금감원에서 받은 12개월 예금·적금 전부로 계산한 숫자 묶음이다.
/// 앱은 계산하지 않고 받아서 보여 주기만 한다 (db.json에는 상위 상품만 있어서).
class MarketStats {
  const MarketStats({
    required this.asOf,
    required this.source,
    required this.n,
    required this.excludedForKids,
    required this.groups,
    required this.all,
    required this.picked,
    required this.firstCustomerOnly,
    required this.ageLimited,
    required this.versusMarket,
    required this.marketSource,
    this.changes,
  });

  final DateTime asOf;
  final String source;

  /// 센 상품 수 (아이 전용 상품은 뺐다)
  final int n;
  final int excludedForKids;

  /// 은행 예금 · 저축은행 예금 · 은행 적금 · 저축은행 적금
  final List<StatsGroup> groups;
  final StatsGroup all;

  /// 그중 앱 목록에 남긴 예금·적금
  final StatsGroup picked;
  final int firstCustomerOnly;
  final int ageLimited;
  final List<VersusMarket> versusMarket;
  final String marketSource;

  /// 돈워리가 쌓은 금리 기록으로 본 변화. 기록이 하루치뿐이면 null.
  final RateChanges? changes;

  factory MarketStats.fromJson(Map<String, dynamic> j) {
    final cond = j['conditions'] as Map<String, dynamic>? ?? const {};
    return MarketStats(
      asOf: DateTime.tryParse(j['asOf'] as String? ?? '') ?? DateTime.now(),
      source: j['source'] as String? ?? '',
      n: (j['n'] as num?)?.toInt() ?? 0,
      excludedForKids: (j['excludedForKids'] as num?)?.toInt() ?? 0,
      groups: [
        for (final g in j['groups'] as List<dynamic>? ?? const [])
          StatsGroup.fromJson(g as Map<String, dynamic>),
      ],
      all: StatsGroup.fromJson(j['all'] as Map<String, dynamic>? ?? const {}),
      picked: StatsGroup.fromJson(
        j['picked'] as Map<String, dynamic>? ?? const {},
      ),
      firstCustomerOnly: (cond['firstCustomerOnly'] as num?)?.toInt() ?? 0,
      ageLimited: (cond['ageLimited'] as num?)?.toInt() ?? 0,
      versusMarket: [
        for (final v in j['versusMarket'] as List<dynamic>? ?? const [])
          VersusMarket.fromJson(v as Map<String, dynamic>),
      ],
      marketSource: j['marketSource'] as String? ?? '',
      changes: RateChanges.tryParse(j['changes']),
    );
  }
}

/// 최고 금리 변화 (tools/finlife/stats.mjs buildChanges)
class RateChanges {
  const RateChanges({
    required this.days,
    required this.from,
    required this.n,
    required this.up,
    required this.down,
    required this.topUp,
    required this.topDown,
    this.lastFrom,
    this.lastUp = 0,
    this.lastDown = 0,
  });

  /// 금리를 받아 기록한 날 수 (오늘 포함)
  final int days;

  /// 처음 기록한 날
  final DateTime from;
  final int n;
  final int up;
  final int down;
  final List<RateMove> topUp;
  final List<RateMove> topDown;

  /// 지난번 받은 날과 그 뒤로 오른·내린 상품 수
  final DateTime? lastFrom;
  final int lastUp;
  final int lastDown;

  static RateChanges? tryParse(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final first = json['sinceFirst'];
    if (first is! Map<String, dynamic>) return null;
    final last = json['sinceLast'] as Map<String, dynamic>?;
    List<RateMove> moves(Object? list) => [
      for (final m in list as List<dynamic>? ?? const [])
        RateMove.fromJson(m as Map<String, dynamic>),
    ];
    return RateChanges(
      days: (json['dates'] as List<dynamic>? ?? const []).length,
      from: DateTime.parse(first['from'] as String),
      n: (first['n'] as num?)?.toInt() ?? 0,
      up: (first['up'] as num?)?.toInt() ?? 0,
      down: (first['down'] as num?)?.toInt() ?? 0,
      topUp: moves(first['topUp']),
      topDown: moves(first['topDown']),
      lastFrom: DateTime.tryParse(last?['from'] as String? ?? ''),
      lastUp: (last?['up'] as num?)?.toInt() ?? 0,
      lastDown: (last?['down'] as num?)?.toInt() ?? 0,
    );
  }
}

class RateMove {
  const RateMove({
    required this.name,
    required this.provider,
    required this.before,
    required this.after,
  });

  final String name;
  final String provider;
  final double before;
  final double after;

  double get diff => after - before;

  factory RateMove.fromJson(Map<String, dynamic> j) => RateMove(
    name: j['name'] as String? ?? '',
    provider: j['provider'] as String? ?? '',
    before: (j['before'] as num?)?.toDouble() ?? 0,
    after: (j['after'] as num?)?.toDouble() ?? 0,
  );
}

class StatsGroup {
  const StatsGroup({
    required this.label,
    required this.n,
    this.baseAvg,
    this.maxAvg,
    this.bonusAvg,
    this.bigBonusShare,
  });

  final String label;
  final int n;

  /// 우대 조건 없이 받는 기본 금리 평균 (연 %)
  final double? baseAvg;

  /// 우대 조건을 모두 채웠을 때 최대 금리 평균
  final double? maxAvg;

  /// 최대 - 기본 평균 (%p)
  final double? bonusAvg;

  /// 우대 조건을 채워야 1%p 넘게 더 받는 상품 비율 (0~1)
  final double? bigBonusShare;

  static double? _d(Object? v) => (v as num?)?.toDouble();

  factory StatsGroup.fromJson(Map<String, dynamic> j) => StatsGroup(
    label: j['label'] as String? ?? '',
    n: (j['n'] as num?)?.toInt() ?? 0,
    baseAvg: _d(j['baseAvg']),
    maxAvg: _d(j['maxAvg']),
    bonusAvg: _d(j['bonusAvg']),
    bigBonusShare: _d(j['bigBonusShare']),
  );
}

/// 한국은행 시중 평균(가장 최근 달)보다 기본 금리가 높거나 같은 상품 비율
class VersusMarket {
  const VersusMarket({
    required this.label,
    required this.marketLabel,
    required this.marketRate,
    required this.marketMonth,
    required this.aboveShare,
  });

  final String label;
  final String marketLabel;
  final double marketRate;

  /// 'YYYY-MM'
  final String marketMonth;
  final double aboveShare;

  factory VersusMarket.fromJson(Map<String, dynamic> j) => VersusMarket(
    label: j['label'] as String? ?? '',
    marketLabel: j['marketLabel'] as String? ?? '',
    marketRate: (j['marketRate'] as num?)?.toDouble() ?? 0,
    marketMonth: j['marketMonth'] as String? ?? '',
    aboveShare: (j['aboveShare'] as num?)?.toDouble() ?? 0,
  );
}
