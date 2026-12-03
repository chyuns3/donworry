class SurveyOption {
  const SurveyOption(this.label, this.score);

  final String label;
  final int score;
}

class SurveyQuestion {
  const SurveyQuestion({
    required this.id,
    required this.title,
    required this.help,
    required this.options,
  });

  final String id;
  final String title;
  final String help;
  final List<SurveyOption> options;
}

/// 나이 질문(첫 화면) 다음에 나오는 6개 질문. 점수가 높을수록 위험을 더 감수할 수 있다.
/// 한 질문 안에서 점수는 겹치지 않는다.
const surveyQuestions = <SurveyQuestion>[
  SurveyQuestion(
    id: 'purpose',
    title: '이 돈은 어디에 쓰실 건가요?',
    help: '쓰임새에 따라 맞는 상품이 달라져요',
    options: [
      SurveyOption('곧 생활비로 써야 해요', 0),
      SurveyOption('목돈을 모으고 싶어요', 1),
      SurveyOption('노후를 준비하고 싶어요', 2),
      SurveyOption('당장 안 쓰는 돈을 불리고 싶어요', 3),
    ],
  ),
  SurveyQuestion(
    id: 'period',
    title: '얼마 동안 넣어 둘 수 있나요?',
    help: '오래 둘수록 오르내림을 기다릴 시간이 생겨요',
    options: [
      SurveyOption('1년 안에 꺼내야 해요', 0),
      SurveyOption('1~3년 정도요', 2),
      SurveyOption('3년 넘게 괜찮아요', 3),
    ],
  ),
  SurveyQuestion(
    id: 'loss',
    title: '넣은 돈이 줄어들면\n어디까지 괜찮으세요?',
    help: '가장 중요한 질문이에요. 솔직하게 골라 주세요',
    options: [
      SurveyOption('원금은 꼭 지켜야 해요', 0),
      SurveyOption('10% 정도 줄어도 괜찮아요', 1),
      SurveyOption('30% 정도 줄어도 괜찮아요', 2),
      SurveyOption('절반 넘게 줄어도 버틸 수 있어요', 3),
    ],
  ),
  SurveyQuestion(
    id: 'experience',
    title: '해 본 적 있는 걸 골라 주세요',
    help: '가장 위험했던 경험 하나만 골라 주세요',
    options: [
      SurveyOption('예금이나 적금만 해 봤어요', 0),
      SurveyOption('펀드나 ETF를 해 봤어요', 1),
      SurveyOption('주식을 직접 사 봤어요', 2),
      SurveyOption('코인이나 선물을 해 봤어요', 3),
    ],
  ),
  SurveyQuestion(
    id: 'emergency',
    title: '갑자기 돈이 필요할 때\n쓸 비상금이 있나요?',
    help: '비상금이 없으면 손실이 났을 때 급하게 팔게 돼요',
    options: [
      SurveyOption('아직 없어요', 0),
      SurveyOption('1~2달 생활비 정도 있어요', 1),
      SurveyOption('3달 생활비 넘게 있어요', 2),
    ],
  ),
  SurveyQuestion(
    id: 'share',
    title: '모아 둔 돈 중\n얼마를 여기에 넣으실 건가요?',
    help: '비중이 클수록 손실이 생활에 주는 영향이 커져요',
    options: [
      SurveyOption('절반 넘게 넣을 거예요', 0),
      SurveyOption('10~50% 정도요', 2),
      SurveyOption('10%보다 적게요', 3),
    ],
  ),
];
