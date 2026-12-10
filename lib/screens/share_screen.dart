import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app/easy.dart';
import '../app/motion.dart';
import '../app/theme.dart';
import '../logic/share_text.dart';
import '../viewmodels/favorite_provider.dart';
import '../viewmodels/product_provider.dart';
import '../viewmodels/profile_provider.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';

/// 가족에게 보내기: 보낼 글을 먼저 보여 주고, 복사만 한다. 앱이 직접 보내지 않는다.
/// Stateful: "복사했어요" 표시가 복사한 뒤에만 바뀌어서
class ShareScreen extends StatefulWidget {
  const ShareScreen({super.key});

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  bool _copied = false;

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.mediumImpact();
    if (!mounted) return;
    setState(() => _copied = true);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            say(context, '복사했어요. 카카오톡이나 문자에 붙여 넣어 보내세요',
                '복사했어요. 카카오톡 대화창을 길게 눌러 붙여 넣으세요'),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>().profile;
    // '처음부터 다시 하기'로 지운 직후, 화면이 바뀌는 동안에는 빈 화면으로 둔다.
    if (profile == null) return const SizedBox.shrink();
    final favorites = context.watch<FavoriteProvider>().items;
    final products = context.watch<ProductProvider>();
    final text = ShareText.build(
      profile: profile,
      favorites: favorites,
      asOf: products.asOf,
      isSample: products.isSample,
      easy: EasyMode.of(context),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('가족에게 보내기', style: AppText.label),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Text(
                  say(context, '혼자 정하기 어려우면\n가족과 같이 보세요',
                      '혼자 정하기 어려우면\n가족에게 물어보세요'),
                  style: AppText.title,
                ),
                const SizedBox(height: 8),
                Text(
                  say(context, '아래 글을 복사해서 카카오톡이나 문자로 보내면 돼요. 앱이 직접 보내지는 않아요',
                      '아래 글을 복사해서 카카오톡이나 문자에 붙여 넣으세요. 앱이 대신 보내지 않아요'),
                  style: AppText.body,
                ),
                const SizedBox(height: 20),
                FadeSlideIn(
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.chat_bubble_outline,
                                size: 16, color: AppColors.textMuted),
                            const SizedBox(width: 6),
                            Text('보낼 글 미리 보기', style: AppText.caption),
                          ],
                        ),
                        const SizedBox(height: 12),
                        AnimatedSize(
                          duration: Motion.of(context, Motion.base),
                          curve: Motion.curve,
                          alignment: Alignment.topCenter,
                          child: SelectableText(
                            text,
                            style: AppText.body.copyWith(
                              color: AppColors.text,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (favorites.isEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    say(context, '관심 상품을 담으면 함께 보내져요',
                        '눈여겨본 곳을 담아 두면 같이 보내져요'),
                    style: AppText.caption,
                  ),
                ],
              ],
            ),
          ),
          BottomCta(
            children: [
              AppButton(
                label: _copied ? '복사했어요' : '글 복사하기',
                onPressed: () => _copy(text),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
