import '../app/format.dart';
import '../models/product.dart';
import '../models/profile.dart';
import 'money_steps.dart';
import 'recommender.dart';

/// 가족에게 보낼 글. 앱이 직접 보내지 않고, 사용자가 복사해서 붙여 넣는다.
class ShareText {
  ShareText._();

  static String build({
    required Profile profile,
    required List<Product> favorites,
    required DateTime asOf,
    required bool isSample,
    bool easy = false,
  }) {
    final type = profile.type;
    final step = moneySteps[MoneySteps.current(profile)];
    final lines = <String>[
      easy ? '[돈워리] 제 돈 관리 결과예요' : '[돈워리] 투자 성향 진단 결과를 보내요',
      '',
      '· 나이: 만 ${profile.age}세',
      '· ${easy ? '나에게 맞는 방식' : '투자 성향'}: ${type.label} (${easy ? type.easySummary : type.summary})',
      '· ${easy ? '지금 할 일' : '지금 단계'}: ${MoneySteps.current(profile) + 1}단계 ${easy ? step.easyTitle : step.title}',
    ];
    if (favorites.isNotEmpty) {
      lines
        ..add('')
        ..add(easy ? '눈여겨본 곳' : '관심 상품');
      for (final p in favorites) {
        lines.add(
          '- ${p.name} (${p.provider}) ${Recommender.rateText(p, profile, easy: easy)}'
          '${p.depositProtected ? '' : easy ? ', 줄어들 수 있음' : ', 원금 손실 가능'}',
        );
      }
    }
    lines
      ..add('')
      ..add(easy ? '같이 한번 봐 주세요.' : '같이 봐 주시면 좋겠어요.')
      ..add(
        '※ 정보 제공 목적이며 투자 권유가 아니에요. '
        '${isSample ? '예시 금리' : '금리'}(${dotDate(asOf)} 기준)예요.',
      );
    return lines.join('\n');
  }
}
