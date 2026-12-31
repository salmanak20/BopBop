import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Limits text the way the game rules measure it. Some emoji count as several
/// characters there, so Flutter's own limit would accept text that the rules then
/// refuse. Never cuts an emoji or accented letter in half.
class GameTextLimit extends TextInputFormatter {
  const GameTextLimit(this.max);
  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.length <= max) return newValue;
    if (oldValue.text.length == max) return oldValue;
    var text = '';
    for (final character in newValue.text.characters) {
      if (text.length + character.length > max) break;
      text += character;
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// An answer box with a counter that matches the limit above.
class GameAnswerField extends StatelessWidget {
  const GameAnswerField({required this.controller, super.key});
  static const limit = 140;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final used = controller.text.length;
      return TextField(
        controller: controller,
        inputFormatters: const [GameTextLimit(limit)],
        // Names and answers are not for the keyboard to remember, nor for the
        // phone's autofill service to read. Null turns autofill off.
        enableIMEPersonalizedLearning: false,
        autofillHints: null,
        minLines: 3,
        maxLines: 6,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: 'Your short answer',
          hintText: 'Keep it playful and kind.',
          counterText: '$used/$limit',
          semanticCounterText: '${limit - used} characters left',
        ),
      );
    },
  );
}
