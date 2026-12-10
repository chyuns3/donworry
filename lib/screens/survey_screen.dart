import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app/easy.dart';
import '../app/motion.dart';
import '../app/theme.dart';
import '../logic/survey.dart';
import '../viewmodels/profile_provider.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import '../widgets/easy_toggle.dart';
import '../widgets/marketing_consent.dart';
import '../widgets/option_tile.dart';
import 'home_shell.dart';
import 'result_screen.dart';
import 'start_screen.dart';

/// 한 화면에 질문 하나. 나이(입력) → 선택 질문 6개.
/// Stateful: 지금 질문 번호, 고른 답, 나이 입력, 동의 체크가 설문 동안만 바뀌어서
class SurveyScreen extends StatefulWidget {
  const SurveyScreen({super.key});

  @override
  State<SurveyScreen> createState() => _SurveyScreenState();
}

class _SurveyScreenState extends State<SurveyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _ageController = TextEditingController();
  final Map<String, int> _scores = {};
  int _step = 0;
  bool _forward = true;

  /// 광고 수신 동의. 다크패턴 예시(✕)에서는 미리 체크된 채로 시작한다.
  late bool _consent;

  int get _total => surveyQuestions.length + 1;
  bool get _isLast => _step == _total - 1;

  bool get _canNext => _step == 0
      ? _ageController.text.isNotEmpty
      : _scores.containsKey(surveyQuestions[_step - 1].id);

  @override
  void initState() {
    super.initState();
    _consent = context.read<ProfileProvider>().darkPatternDemo;
    _ageController.addListener(() => setState(() {}));
  }

  void _switchConsentVersion() {
    final provider = context.read<ProfileProvider>();
    final dark = !provider.darkPatternDemo;
    provider.setDarkPatternDemo(dark);
    setState(() => _consent = dark);
  }

  @override
  void dispose() {
    _ageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_step == 0) {
      if (!_formKey.currentState!.validate()) {
        HapticFeedback.lightImpact();
        return;
      }
      FocusScope.of(context).unfocus();
    }
    if (_isLast) {
      _finish();
      return;
    }
    setState(() {
      _forward = true;
      _step++;
    });
  }

  /// 답을 고르면 체크가 보일 만큼 잠깐 기다렸다가 다음 질문으로 넘어간다.
  /// 마지막 질문은 동의 항목과 '결과 보기'가 있어 자동으로 넘기지 않는다.
  /// 스크린리더를 쓰는 중이면 읽던 자리를 잃지 않게 넘기지 않고 '다음'을 누르게 둔다.
  void _pick(SurveyQuestion question, int score) {
    setState(() => _scores[question.id] = score);
    if (_isLast || MediaQuery.accessibleNavigationOf(context)) return;
    final step = _step;
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (mounted && _step == step) _next();
    });
  }

  void _back() {
    if (_step == 0) {
      _leave();
      return;
    }
    setState(() {
      _forward = false;
      _step--;
    });
  }

  /// 첫 화면에서 뒤로: 쌓인 화면이 있으면 그리로, 없으면(다시 진단으로 들어온 경우 등)
  /// 진단 결과가 있으면 홈, 없으면 시작 화면으로 간다.
  void _leave() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }
    final hasProfile = context.read<ProfileProvider>().profile != null;
    navigator.pushAndRemoveUntil(
      fadeRoute<void>(hasProfile ? const HomeShell() : const StartScreen()),
      (_) => false,
    );
  }

  void _finish() {
    final provider = context.read<ProfileProvider>();
    final messenger = ScaffoldMessenger.of(context);
    provider.diagnose(
      age: int.parse(_ageController.text),
      scores: Map.of(_scores),
    );
    // json-server 쓰기(POST/PATCH /profiles)가 실패하면 알려 준다. 휴대폰에는 이미 저장됨.
    provider.serverSave?.then((ok) {
      if (ok) return;
      messenger.showSnackBar(const SnackBar(
        content: Text('진단 결과를 서버에 저장하지 못했어요. 휴대폰에는 저장했어요'),
      ));
    });
    provider.setMarketingConsent(_consent);
    Navigator.of(context).pushReplacement(fadeRoute<void>(const ResultScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step == 0 && Navigator.of(context).canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          // 위의 X는 언제나 진단을 그만두고 나가기. 한 질문 뒤로는 아래 '이전'.
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: '진단 그만두기',
            onPressed: _leave,
          ),
          title: Text('${_step + 1} / $_total', style: AppText.caption),
          actions: const [EasyToggleButton()],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(3),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: (_step + 1) / _total),
              duration: Motion.of(context, Motion.slow),
              curve: Motion.curve,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 3,
                backgroundColor: AppColors.fill,
                color: AppColors.accent,
              ),
            ),
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: Motion.of(context, Motion.base),
                switchInCurve: Motion.curve,
                switchOutCurve: Curves.easeIn,
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.topLeft,
                  children: [...previous, ?current],
                ),
                transitionBuilder: (child, animation) {
                  final incoming = child.key == ValueKey(_step);
                  final direction = _forward ? 1.0 : -1.0;
                  final dx = direction * (incoming ? 0.08 : -0.08);
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(begin: Offset(dx, 0), end: Offset.zero)
                          .animate(animation),
                      child: child,
                    ),
                  );
                },
                child: KeyedSubtree(
                  key: ValueKey(_step),
                  child: _step == 0
                      ? _buildAgeStep()
                      : _buildQuestion(surveyQuestions[_step - 1]),
                ),
              ),
            ),
            BottomCta(
              children: [
                AnimatedSize(
                  duration: Motion.of(context, Motion.base),
                  curve: Motion.curve,
                  child: _isLast
                      ? Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: MarketingConsent(
                            darkPattern:
                                context.watch<ProfileProvider>().darkPatternDemo,
                            value: _consent,
                            onChanged: (v) => setState(() => _consent = v),
                            onSwitchVersion: _switchConsentVersion,
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
                _buildButtons(),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 나이: '다음'. 선택 질문: 고르면 저절로 넘어가니 '이전'만.
  /// 마지막 질문: '이전' + '결과 보기'. 스크린리더를 쓰면 자동으로 넘기지 않으니 '다음'도 둔다.
  Widget _buildButtons() {
    if (_step == 0) {
      return AppButton(label: '다음', onPressed: _canNext ? _next : null);
    }
    final manualNext = _isLast || MediaQuery.accessibleNavigationOf(context);
    final back = AppButton(
      label: '이전',
      tone: ButtonTone.neutral,
      onPressed: _back,
    );
    if (!manualNext) return back;
    return Row(
      children: [
        Expanded(child: back),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: AppButton(
            label: _isLast ? '결과 보기' : '다음',
            onPressed: _canNext ? _next : null,
          ),
        ),
      ],
    );
  }

  Widget _buildAgeStep() {
    const big = TextStyle(fontSize: 32);
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        children: [
          const Text('나이를 알려 주세요', style: AppText.title),
          const SizedBox(height: 8),
          Text(
            say(context, '나이에 따라 가입할 수 있는 상품과 세금 혜택이 달라져요',
                '나이에 따라 들 수 있는 곳과 세금을 덜 내는 방법이 달라져요'),
            style: AppText.body,
          ),
          const SizedBox(height: 32),
          TextFormField(
            controller: _ageController,
            autofocus: true,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            style: AppText.figure.merge(big),
            cursorColor: AppColors.accent,
            decoration: InputDecoration(
              hintText: '예) 25',
              hintStyle: AppText.figure
                  .merge(big)
                  .copyWith(color: AppColors.lineStrong),
              suffixText: '세',
              suffixStyle: AppText.heading,
              enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.lineStrong),
              ),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.accent, width: 2),
              ),
              errorStyle: const TextStyle(color: AppColors.warn, fontSize: 14),
            ),
            validator: (value) {
              final age = int.tryParse(value ?? '');
              if (age == null) return '나이를 숫자로 적어 주세요';
              if (age < 19) return '만 19세부터 이용할 수 있어요';
              if (age > 120) return '나이를 한 번 더 확인해 주세요';
              return null;
            },
            onFieldSubmitted: (_) {
              if (_canNext) _next();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildQuestion(SurveyQuestion question) {
    final easy = EasyMode.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        Text(keepWords(question.titleText(easy)), style: AppText.title),
        const SizedBox(height: 8),
        Text(keepWords(question.helpText(easy)), style: AppText.body),
        const SizedBox(height: 28),
        for (var i = 0; i < question.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FadeSlideIn(
              delay: Duration(milliseconds: 40 * i),
              child: OptionTile(
                label: question.options[i].text(easy),
                selected: _scores[question.id] == question.options[i].score,
                onTap: () => _pick(question, question.options[i].score),
              ),
            ),
          ),
      ],
    );
  }
}
