import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/format.dart';
import '../app/motion.dart';
import '../app/theme.dart';
import 'buttons.dart';

/// 아래에서 올라오는 숫자 키패드. 범위를 벗어나면 겁주지 않고 바로 고칠 방법을 준다.
Future<int?> showAmountSheet(
  BuildContext context, {
  required int initial,
  required bool monthly,
  String? title,
  int max = 50000000,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _AmountSheet(
      initial: initial,
      monthly: monthly,
      title: title,
      max: max,
    ),
  );
}

class _AmountSheet extends StatefulWidget {
  const _AmountSheet({
    required this.initial,
    required this.monthly,
    required this.title,
    required this.max,
  });

  final int initial;
  final bool monthly;
  final String? title;
  final int max;

  @override
  State<_AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends State<_AmountSheet> {
  static const _min = 10000;
  int get _max => widget.max;
  static const _quick = [10000, 100000, 1000000, 10000000];

  late int _value = widget.initial;

  bool get _tooSmall => _value < _min;
  bool get _tooBig => _value > _max;
  bool get _valid => !_tooSmall && !_tooBig;

  void _press(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      if (key == 'del') {
        _value ~/= 10;
        return;
      }
      final next = int.parse('$_value$key');
      if (next <= 999999999) _value = next;
    });
  }

  void _add(int amount) {
    HapticFeedback.selectionClick();
    setState(() => _value = (_value + amount).clamp(0, 999999999));
  }

  @override
  Widget build(BuildContext context) {
    final duration = Motion.of(context, Motion.base);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title ?? (widget.monthly ? '매달 얼마씩 넣을까요?' : '얼마를 넣을까요?'),
              style: AppText.heading,
            ),
            const SizedBox(height: 16),
            AnimatedDefaultTextStyle(
              duration: duration,
              style: AppText.figure.copyWith(
                fontSize: 32,
                color: _valid ? AppColors.text : AppColors.warn,
              ),
              child: Text(won(_value)),
            ),
            SizedBox(
              height: 44,
              child: AnimatedSwitcher(
                duration: duration,
                child: _valid
                    ? Align(
                        key: const ValueKey('ok'),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _value >= 10000 ? '약 ${comma(_value ~/ 10000)}만 원' : '',
                          style: AppText.caption,
                        ),
                      )
                    : Row(
                        key: ValueKey(_tooBig),
                        children: [
                          Expanded(
                            child: Text(
                              _tooBig
                                  ? '${manWon(_max)}까지 계산할 수 있어요'
                                  : '1만 원부터 계산할 수 있어요',
                              style: AppText.caption.copyWith(
                                color: AppColors.warn,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () =>
                                setState(() => _value = _tooBig ? _max : _min),
                            child: Text(_tooBig ? '${manWon(_max)}으로 맞추기' : '1만 원으로 맞추기'),
                          ),
                        ],
                      ),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final amount in _quick)
                  PressScale(
                    child: Material(
                      color: AppColors.fill,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => _add(amount),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Text(
                            '+${manWon(amount)}',
                            style: AppText.caption.copyWith(
                              color: AppColors.text,
                              fontWeight: FontWeight.w500,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 2.2,
              children: [
                for (final key in const ['1', '2', '3', '4', '5', '6', '7', '8', '9', '00', '0', 'del'])
                  _KeyButton(keyValue: key, onPressed: () => _press(key)),
              ],
            ),
            const SizedBox(height: 8),
            AppButton(
              label: '확인',
              onPressed: _valid ? () => Navigator.of(context).pop(_value) : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({required this.keyValue, required this.onPressed});

  final String keyValue;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isDelete = keyValue == 'del';
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onPressed,
      child: Center(
        child: isDelete
            ? const Icon(
                Icons.backspace_outlined,
                color: AppColors.textSub,
                semanticLabel: '지우기',
              )
            : Text(
                keyValue,
                style: AppText.figure.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w500,
                ),
              ),
      ),
    );
  }
}
