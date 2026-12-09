/// 금융 사기에서 자주 나오는 말. 들은 말을 고르면 얼마나 의심스러운지 알려 준다.
/// 판정은 단순 개수 기준이고, 화면에서는 '확인할 곳'을 함께 보여 준다.
class FraudSignal {
  const FraudSignal(this.id, this.text, this.why);

  final String id;

  /// 사용자가 들었을 법한 말
  final String text;

  /// 왜 의심해야 하는지 한 줄
  final String why;
}

const fraudSignals = <FraudSignal>[
  FraudSignal(
    'guarantee',
    '원금도 지켜 주고 이자도 많이 준다고 했어요',
    '돈이 안 줄면서 이자를 많이 주는 상품은 없어요. 은행 예금도 연 3~4%예요',
  ),
  FraudSignal(
    'hurry',
    '오늘만, 지금만 된다며 서두르라고 했어요',
    '생각할 시간을 안 주는 건 사기에서 가장 흔한 방법이에요',
  ),
  FraudSignal(
    'authority',
    '검찰·금융감독원·은행 직원이라며 돈을 옮기라고 했어요',
    '나라 기관과 은행은 전화로 돈을 옮기라고 하지 않아요',
  ),
  FraudSignal(
    'link',
    '문자나 카톡으로 온 링크에서 앱을 깔라고 했어요',
    '모르는 앱을 깔면 휴대폰 속 정보와 돈이 빠져나갈 수 있어요',
  ),
  FraudSignal(
    'family',
    '가족이라며 휴대폰이 고장 났다고 돈을 보내 달라고 했어요',
    '먼저 그 가족에게 원래 번호로 전화해 확인해 보세요',
  ),
  FraudSignal(
    'leading',
    '단톡방이나 유튜브에서 수익을 인증하며 투자를 권했어요',
    '수익 인증 사진은 쉽게 꾸밀 수 있어요. 등록된 회사인지 먼저 확인하세요',
  ),
];

enum FraudLevel { clear, caution, danger }

class FraudCheck {
  FraudCheck._();

  /// 0개: 흔한 신호 없음, 1개: 의심, 2개 이상: 사기일 가능성 큼
  static FraudLevel judge(int count) => switch (count) {
        0 => FraudLevel.clear,
        1 => FraudLevel.caution,
        _ => FraudLevel.danger,
      };
}

/// 어디에 물어보면 되는지. 앱이 전화를 대신 걸지 않고 번호만 보여 준다.
const fraudContacts = <(String, String, String)>[
  ('1332', '금융감독원', '이 상품이나 회사가 진짜인지 물어봐요'),
  ('112', '경찰', '이미 돈을 보냈다면 바로 막아 달라고 해요'),
];
