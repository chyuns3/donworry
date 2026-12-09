class SurveyOption {
  const SurveyOption(this.label, this.score, {this.easyLabel});

  final String label;
  final int score;

  /// 쉬운 말로 보기에서 쓰는 선택지. 없으면 label을 그대로 쓴다.
  final String? easyLabel;

  String text(bool easy) => easy ? (easyLabel ?? label) : label;
}

class SurveyQuestion {
  const SurveyQuestion({
    required this.id,
    required this.title,
    required this.help,
    required this.options,
    this.easyTitle,
    this.easyHelp,
  });

  final String id;
  final String title;
  final String help;
  final List<SurveyOption> options;

  /// 쉬운 말로 보기: 퍼센트 대신 실제 금액 예시, 어려운 말 대신 풀어 쓴 말
  final String? easyTitle;
  final String? easyHelp;

  String titleText(bool easy) => easy ? (easyTitle ?? title) : title;
  String helpText(bool easy) => easy ? (easyHelp ?? help) : help;
}

/// 나이 질문(첫 화면) 다음에 나오는 6개 질문. 점수가 높을수록 위험을 더 감수할 수 있다.
/// 한 질문 안에서 점수는 겹치지 않는다.
const surveyQuestions = <SurveyQuestion>[
  SurveyQuestion(
    id: 'purpose',
    title: '이 돈은 어디에 쓰실 건가요?',
    help: '쓰임새에 따라 맞는 상품이 달라져요',
    easyHelp: '어디에 쓸 돈인지에 따라 알맞은 곳이 달라요',
    options: [
      SurveyOption('곧 생활비로 써야 해요', 0),
      SurveyOption('목돈을 모으고 싶어요', 1, easyLabel: '큰돈을 모으고 싶어요'),
      SurveyOption('노후를 준비하고 싶어요', 2, easyLabel: '나이 들어 쓸 돈을 준비해요'),
      SurveyOption('당장 안 쓰는 돈을 불리고 싶어요', 3, easyLabel: '당분간 안 쓰는 돈을 늘리고 싶어요'),
    ],
  ),
  SurveyQuestion(
    id: 'period',
    title: '얼마 동안 넣어 둘 수 있나요?',
    help: '오래 둘수록 오르내림을 기다릴 시간이 생겨요',
    easyTitle: '언제까지 안 꺼내고\n둘 수 있나요?',
    easyHelp: '오래 둘 수 있으면, 잠깐 줄어도 다시 오를 때까지 기다릴 수 있어요',
    options: [
      SurveyOption('1년 안에 꺼내야 해요', 0),
      SurveyOption('1~3년 정도요', 2, easyLabel: '1년에서 3년 정도요'),
      SurveyOption('3년 넘게 괜찮아요', 3),
    ],
  ),
  SurveyQuestion(
    id: 'loss',
    title: '넣은 돈이 줄어들면\n어디까지 괜찮으세요?',
    help: '가장 중요한 질문이에요. 솔직하게 골라 주세요',
    easyTitle: '100만 원을 넣었는데 줄었어요.\n어디까지 괜찮으세요?',
    options: [
      SurveyOption('원금은 꼭 지켜야 해요', 0, easyLabel: '100만 원은 꼭 지켜야 해요'),
      SurveyOption('10% 정도 줄어도 괜찮아요', 1, easyLabel: '90만 원이 돼도 괜찮아요'),
      SurveyOption('30% 정도 줄어도 괜찮아요', 2, easyLabel: '70만 원이 돼도 괜찮아요'),
      SurveyOption('절반 넘게 줄어도 버틸 수 있어요', 3, easyLabel: '50만 원보다 적어져도 버틸 수 있어요'),
    ],
  ),
  SurveyQuestion(
    id: 'experience',
    title: '해 본 적 있는 걸 골라 주세요',
    help: '가장 위험했던 경험 하나만 골라 주세요',
    easyHelp: '여러 개면 돈이 가장 많이 오르내렸던 것 하나만 골라 주세요',
    options: [
      SurveyOption('예금이나 적금만 해 봤어요', 0, easyLabel: '은행 예금이나 적금만 해 봤어요'),
      SurveyOption('펀드나 ETF를 해 봤어요', 1, easyLabel: '여러 회사에 나눠 넣는 투자(펀드)를 해 봤어요'),
      SurveyOption('주식을 직접 사 봤어요', 2, easyLabel: '회사 주식을 직접 사 봤어요'),
      SurveyOption('코인이나 선물을 해 봤어요', 3, easyLabel: '코인처럼 크게 오르내리는 걸 해 봤어요'),
    ],
  ),
  SurveyQuestion(
    id: 'emergency',
    title: '갑자기 돈이 필요할 때\n쓸 비상금이 있나요?',
    help: '비상금이 없으면 손실이 났을 때 급하게 팔게 돼요',
    easyTitle: '병원비처럼 갑자기 돈이 필요할 때\n꺼내 쓸 돈이 있나요?',
    easyHelp: '꺼내 쓸 돈이 없으면, 돈이 줄었을 때도 급하게 빼야 해요',
    options: [
      SurveyOption('아직 없어요', 0),
      SurveyOption('1~2달 생활비 정도 있어요', 1, easyLabel: '한두 달 생활비 정도 있어요'),
      SurveyOption('3달 생활비 넘게 있어요', 2, easyLabel: '석 달 생활비보다 많이 있어요'),
    ],
  ),
  SurveyQuestion(
    id: 'share',
    title: '모아 둔 돈 중\n얼마를 여기에 넣으실 건가요?',
    help: '비중이 클수록 손실이 생활에 주는 영향이 커져요',
    easyTitle: '모아 둔 돈이 1,000만 원이라면\n얼마를 넣으실 건가요?',
    easyHelp: '많이 넣을수록, 줄었을 때 생활이 더 힘들어져요',
    options: [
      SurveyOption('절반 넘게 넣을 거예요', 0, easyLabel: '500만 원보다 많이 넣을 거예요'),
      SurveyOption('10~50% 정도요', 2, easyLabel: '100만 원에서 500만 원 정도요'),
      SurveyOption('10%보다 적게요', 3, easyLabel: '100만 원보다 적게요'),
    ],
  ),
];
