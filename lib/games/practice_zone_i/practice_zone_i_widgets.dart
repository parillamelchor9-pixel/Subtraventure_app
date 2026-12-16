import '../shared/session_layout.dart';

import 'package:flutter/material.dart';

import '../build_and_regroup_ii/session4_widgets.dart'
    show BaseTenRod, BaseTenCube;
import 'practice_zone_i_controller.dart';

const practiceAssets = 'assets/images/practice_zone1/';
const practiceButtons = '${practiceAssets}icons,button&elements/';
const practiceInk = Color(0xff542100);
const practiceBlue = Color(0xff0057c8);
const practiceGreen = Color(0xff009e31);

class PracticeLabel extends StatelessWidget {
  const PracticeLabel(
    this.text, {
    super.key,
    this.size = 20,
    this.color = practiceInk,
  });
  final String text;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w800,
      color: color,
      height: 1.18,
    ),
  );
}

class PracticeEquation extends StatelessWidget {
  const PracticeEquation(
    this.top,
    this.bottom, {
    super.key,
    this.answer,
    this.size = 40,
  });
  final int top, bottom;
  final int? answer;
  final double size;
  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text.rich(
      TextSpan(
        style: TextStyle(fontSize: size, fontWeight: FontWeight.w900),
        children: [
          TextSpan(
            text: '$top',
            style: const TextStyle(color: practiceBlue),
          ),
          const TextSpan(
            text: ' − ',
            style: TextStyle(color: practiceInk),
          ),
          TextSpan(
            text: '$bottom',
            style: const TextStyle(color: Color(0xffdf1027)),
          ),
          if (answer != null)
            TextSpan(
              text: ' = $answer',
              style: const TextStyle(color: Color(0xff007d2d)),
            ),
        ],
      ),
    ),
  );
}

class PracticeAction extends StatelessWidget {
  const PracticeAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.color = practiceGreen,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color color;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 50,
    width: double.infinity,
    child: ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 23),
      label: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        disabledBackgroundColor: const Color(0xffb4b8bc),
        disabledForegroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(color: color.withValues(alpha: .7), width: 2),
        ),
      ),
    ),
  );
}

class PracticeSurface extends StatelessWidget {
  const PracticeSurface({
    super.key,
    required this.child,
    this.color = const Color(0xfffffbed),
    this.border = const Color(0xffffbb5a),
    this.padding = const EdgeInsets.all(8),
  });
  final Widget child;
  final Color color, border;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: border, width: 1.5),
      borderRadius: BorderRadius.circular(12),
    ),
    child: child,
  );
}

class PracticeFrame extends StatelessWidget {
  const PracticeFrame({
    super.key,
    required this.title,
    required this.asset,
    required this.child,
  });
  final String title, asset;
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      SessionPanel(asset: '$practiceAssets$asset', title: title, child: child);
}

class PracticeAnswerFields extends StatelessWidget {
  const PracticeAnswerFields({
    super.key,
    required this.digits,
    required this.focus,
    required this.onSelect,
    this.compact = false,
  });
  final List<String> digits;
  final int focus;
  final void Function(int place) onSelect;
  final bool compact;
  Widget _value(String digit) => Center(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: PracticeLabel(digit, size: 32, color: practiceBlue),
    ),
  );
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var place = 0; place < 2; place++)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Semantics(
              label:
                  '${place == 0 ? 'Tens' : 'Ones'} digit ${digits[place].isEmpty ? 'empty' : digits[place]}',
              child: InkWell(
                key: ValueKey('practice-place-$place'),
                onTap: () => onSelect(place),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: focus == place
                          ? Colors.orange
                          : const Color(0xff8bdaff),
                      width: focus == place ? 3 : 1.5,
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        height: compact ? 18 : 24,
                        alignment: Alignment.center,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: place == 0 ? practiceGreen : practiceBlue,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(8),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            place == 0 ? 'TENS' : 'ONES',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                      if (compact)
                        Expanded(child: _value(digits[place]))
                      else
                        SizedBox(height: 48, child: _value(digits[place])),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class PracticeKeypad extends StatelessWidget {
  const PracticeKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.enabled = true,
    this.compact = false,
  });
  final void Function(int digit) onDigit;
  final VoidCallback onBackspace;
  final bool enabled;
  final bool compact;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var row = 0; row < 3; row++)
        Row(
          children: [
            for (var column = 0; column < 3; column++)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(compact ? 2 : 3),
                  child: _key(row * 3 + column + 1),
                ),
              ),
          ],
        ),
      Row(
        children: [
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(compact ? 2 : 3),
              child: _key(0),
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(compact ? 2 : 3),
              child: SizedBox(
                height: compact ? 30 : 48,
                child: ElevatedButton(
                  key: const ValueKey('practice-backspace'),
                  onPressed: enabled ? onBackspace : null,
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    backgroundColor: const Color(0xffee2847),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Icon(Icons.backspace_outlined),
                ),
              ),
            ),
          ),
        ],
      ),
    ],
  );
  Widget _key(int digit) => SizedBox(
    height: compact ? 30 : 48,
    child: ElevatedButton(
      key: ValueKey('practice-digit-$digit'),
      onPressed: enabled ? () => onDigit(digit) : null,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xff008dff),
        foregroundColor: Colors.white,
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xff0061c7), width: 2),
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '$digit',
          style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900),
        ),
      ),
    ),
  );
}

/// A wide answer area: equation and place values share a row above the keypad.
class PracticeNumberEntry extends StatelessWidget {
  const PracticeNumberEntry({
    super.key,
    required this.progress,
    required this.question,
    this.fields,
    required this.onDigit,
    required this.onBackspace,
    required this.onSubmit,
    required this.submitKey,
    this.submitLabel = 'SUBMIT ANSWER',
    this.enabled = true,
  });
  final Widget progress, question;
  final Widget? fields;
  final void Function(int) onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onSubmit;
  final Key submitKey;
  final String submitLabel;
  final bool enabled;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      progress,
      const SizedBox(height: 4),
      SizedBox(
        height: 56,
        child: Row(
          children: [
            Expanded(
              child: PracticeSurface(
                color: const Color(0xffe7f8ff),
                border: const Color(0xff8edcff),
                child: SessionFit(alignment: Alignment.center, child: question),
              ),
            ),
            if (fields != null) ...[
              const SizedBox(width: 6),
              Expanded(child: fields!),
            ],
          ],
        ),
      ),
      const SizedBox(height: 4),
      PracticeKeypad(
        onDigit: onDigit,
        onBackspace: onBackspace,
        enabled: enabled,
        compact: true,
      ),
      const SizedBox(height: 4),
      SizedBox(
        height: 38,
        child: PracticeAction(
          key: submitKey,
          label: submitLabel,
          icon: Icons.check_rounded,
          onPressed: onSubmit,
        ),
      ),
    ],
  );
}

class PracticeBlockModel extends StatelessWidget {
  const PracticeBlockModel({
    super.key,
    required this.tens,
    required this.ones,
    this.workspace,
    this.onTen,
    this.onOne,
    this.compact = false,
  });
  final int tens, ones;
  final PracticeWorkspace? workspace;
  final void Function(int index)? onTen, onOne;
  final bool compact;
  @override
  Widget build(BuildContext context) => Semantics(
    label:
        '${workspace?.tens ?? tens} tens and ${workspace?.ones ?? ones} ones',
    child: Column(
      children: [
        Row(
          children: [
            Expanded(child: _heading('TENS', practiceGreen)),
            const SizedBox(width: 4),
            Expanded(child: _heading('ONES', practiceBlue)),
          ],
        ),
        SizedBox(height: compact ? 4 : 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: workspace == null
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.topCenter,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < tens; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 1.5,
                              ),
                              child: _piece(i, true),
                            ),
                        ],
                      ),
                    )
                  : Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 3,
                      runSpacing: 4,
                      children: [
                        for (var i = 0; i < tens; i++)
                          if (i != workspace?.exchangedRod &&
                              !(workspace?.removedTens.contains(i) ?? false))
                            _piece(i, true),
                      ],
                    ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 3,
                runSpacing: 4,
                children: [
                  for (var i = 0; i < ones; i++)
                    if (!(workspace?.removedOnes.contains(i) ?? false))
                      _piece(i, false),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: compact ? 4 : 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: PracticeLabel(
            '${workspace?.tens ?? tens} tens and ${workspace?.ones ?? ones} ones',
            size: compact ? 13 : 15,
          ),
        ),
      ],
    ),
  );
  Widget _heading(String label, Color color) => Container(
    height: compact ? 18 : 23,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(7),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 13,
        ),
      ),
    ),
  );
  Widget _piece(int index, bool rod) {
    final w = workspace;
    final piece = SizedBox(
      width: rod ? (compact ? 14 : 17) : (compact ? (w == null ? 16 : 20) : 24),
      height: rod
          ? (compact ? (w == null ? 48 : 64) : 84)
          : (compact ? (w == null ? 16 : 20) : 27),
      child: rod
          ? const BaseTenRod()
          : const BaseTenCube(color: Color(0xff009cff)),
    );
    if (w == null) return piece;
    final active =
        !w.solved &&
        (rod
            ? w.needsExchange && w.exchangedRod == null ||
                  !w.takingOnes &&
                      w.removedOnes.length == w.takeAway % 10 &&
                      w.removedTens.length < w.takeAway ~/ 10
            : w.takingOnes);
    return Semantics(
      button: true,
      label: '${rod ? 'Ten' : 'One'} block ${index + 1}',
      child: GestureDetector(
        key: ValueKey('practice-${rod ? 'ten' : 'one'}-$index'),
        onTap: () => rod ? onTen?.call(index) : onOne?.call(index),
        child: Draggable<int>(
          // Test the finger position, independent of where the block was grabbed.
          dragAnchorStrategy: pointerDragAnchorStrategy,
          data: rod ? index : 100 + index,
          maxSimultaneousDrags: active ? 1 : 0,
          feedback: Material(color: Colors.transparent, child: piece),
          childWhenDragging: Opacity(opacity: .25, child: piece),
          child: piece,
        ),
      ),
    );
  }
}
