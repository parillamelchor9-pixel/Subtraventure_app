import 'package:flutter/material.dart';

import 'player_profile.dart';

const _ink = Color(0xff542700);
const _green = Color(0xff009b28);
const _avatarOrder = [
  'Liam',
  'Ava',
  'Ethan',
  'Mia',
  'Noah',
  'Sofia',
  'Oliver',
  'Luna',
  'Leo',
  'Chloe',
  'Lucas',
  'Zoe',
];

class PlayerSetupScreen extends StatefulWidget {
  const PlayerSetupScreen({super.key, required this.onSaved, this.initial});
  final VoidCallback onSaved;
  final PlayerProfile? initial;
  @override
  State<PlayerSetupScreen> createState() => _PlayerSetupScreenState();
}

class _PlayerSetupScreenState extends State<PlayerSetupScreen> {
  late String avatar = widget.initial?.name ?? 'Liam';
  late int age = widget.initial?.age ?? 7;
  late final ages = PageController(
    initialPage: age - minimumExplorerAge,
    viewportFraction: 1 / 3,
  );
  bool saving = false, saved = false;
  String? error;
  Duration get duration => MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 240);

  @override
  void dispose() {
    ages.dispose();
    super.dispose();
  }

  void _moveAge(int value) {
    if (saving || value < minimumExplorerAge || value > maximumExplorerAge) {
      return;
    }
    ages.animateToPage(
      value - minimumExplorerAge,
      duration: duration,
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _save() async {
    if (saving) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await PlayerProfiles.save(
        PlayerProfile(avatar: avatar.toLowerCase(), age: age),
      );
      if (mounted) {
        setState(() => saved = true);
        // Rebuild PopScope before closing the profile editor.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onSaved();
        });
      }
    } catch (saveError) {
      debugPrint('Could not save explorer: $saveError');
      if (mounted) {
        setState(() {
          saving = false;
          error = 'Could not save. Tap to try again.';
        });
      }
    }
  }

  Widget _heading(String text, double size) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      text,
      style: TextStyle(
        fontFamily: 'Fredoka',
        fontSize: size,
        fontWeight: FontWeight.w600,
        color: _ink,
      ),
    ),
  );

  Widget _avatar(String name) {
    final selected = name == avatar;
    return Semantics(
      label: '$name avatar',
      button: true,
      selected: selected,
      child: GestureDetector(
        key: ValueKey('choose-avatar-${name.toLowerCase()}'),
        onTap: saving ? null : () => setState(() => avatar = name),
        child: AnimatedScale(
          scale: selected ? 1.025 : 1,
          duration: duration,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Padding(
                padding: const EdgeInsets.all(4),
                child: Image.asset(
                  'assets/images/main_screen/avatars/${name.toLowerCase()}.png',
                  fit: BoxFit.contain,
                  cacheWidth: 280,
                  excludeFromSemantics: true,
                ),
              ),
              if (selected)
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: _green, width: 2.5),
                    ),
                  ),
                ),
              if (selected)
                Positioned(
                  right: 1,
                  bottom: 2,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _green,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ageArrow(bool next) {
    final enabled =
        !saving && (next ? age < maximumExplorerAge : age > minimumExplorerAge);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: enabled
              ? const [Color(0xff36d000), Color(0xff00932b)]
              : const [Color(0xffb4c298), Color(0xff90a47f)],
        ),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xff168525), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x330b5a12),
            offset: Offset(0, 3),
            blurRadius: 2,
          ),
        ],
      ),
      child: IconButton(
        tooltip: next ? 'Next age' : 'Previous age',
        onPressed: enabled ? () => _moveAge(age + (next ? 1 : -1)) : null,
        icon: Icon(
          next ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
          color: Colors.white,
          size: 39,
        ),
        padding: EdgeInsets.zero,
      ),
    );
  }

  Widget _ages() => PageView.builder(
    key: const PageStorageKey('age-carousel'),
    controller: ages,
    itemCount: maximumExplorerAge - minimumExplorerAge + 1,
    onPageChanged: (index) => setState(() => age = index + minimumExplorerAge),
    itemBuilder: (context, index) {
      final value = index + minimumExplorerAge;
      final selected = value == age;
      return Center(
        child: Semantics(
          label: '$value years old',
          selected: selected,
          button: true,
          child: GestureDetector(
            onTap: saving ? null : () => _moveAge(value),
            child: AnimatedContainer(
              duration: duration,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: selected ? 84 : 72,
              height: selected ? 86 : 70,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: selected
                      ? const [Color(0xffffef4e), Color(0xffffbd00)]
                      : const [Color(0xfffffcdf), Color(0xffffe4a8)],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: selected
                      ? const Color(0xffee8c00)
                      : const Color(0xffe8c58b),
                  width: selected ? 3 : 1.5,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x336c3a00),
                    offset: Offset(0, 3),
                    blurRadius: 2,
                  ),
                ],
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xfffffff0),
                    width: selected ? 2 : 1,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$value',
                      style: TextStyle(
                        fontFamily: 'Fredoka',
                        fontSize: selected ? 51 : 37,
                        height: 1.1,
                        fontWeight: FontWeight.w600,
                        color: _ink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving || saved,
    child: Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/main_screen/main_background.png',
            fit: BoxFit.cover,
          ),
          SafeArea(
            child: SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: 420,
                  height: 720,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 45,
                        top: 0,
                        width: 330,
                        height: 88,
                        child: Image.asset(
                          'assets/images/main_screen/subtraventure_logo.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const Positioned(
                        left: 15,
                        top: 84,
                        width: 390,
                        height: 624,
                        child: CustomPaint(painter: _ExplorerBoardPainter()),
                      ),
                      Positioned(
                        left: 52,
                        top: 102,
                        width: 316,
                        height: 38,
                        child: _heading('Pick your explorer', 29),
                      ),
                      Positioned(
                        left: 33,
                        top: 151,
                        width: 354,
                        height: 268,
                        child: GridView.count(
                          key: const ValueKey('explorer-avatar-grid'),
                          padding: EdgeInsets.zero,
                          crossAxisCount: 4,
                          mainAxisSpacing: 4,
                          crossAxisSpacing: 4,
                          childAspectRatio: 1,
                          physics: const NeverScrollableScrollPhysics(),
                          children: [
                            for (final name in _avatarOrder) _avatar(name),
                          ],
                        ),
                      ),
                      Positioned(
                        left: 150,
                        top: 428,
                        width: 120,
                        height: 30,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: const Color(0xffe4efb2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 2,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                avatar,
                                key: const ValueKey('selected-avatar-name'),
                                style: const TextStyle(
                                  fontFamily: 'Fredoka',
                                  fontSize: 27,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xff008229),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const Positioned(
                        left: 40,
                        right: 40,
                        top: 470,
                        height: 2,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Color(0x00d3a45a),
                                Color(0xffd3a45a),
                                Color(0x00d3a45a),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 65,
                        top: 482,
                        width: 290,
                        height: 36,
                        child: _heading('How old are you?', 28),
                      ),
                      Positioned(
                        left: 84,
                        top: 524,
                        width: 252,
                        height: 90,
                        child: IgnorePointer(ignoring: saving, child: _ages()),
                      ),
                      Positioned(
                        left: 38,
                        top: 540,
                        width: 43,
                        height: 49,
                        child: _ageArrow(false),
                      ),
                      Positioned(
                        right: 38,
                        top: 540,
                        width: 43,
                        height: 49,
                        child: _ageArrow(true),
                      ),
                      Positioned(
                        left: 70,
                        top: 617,
                        width: 280,
                        height: 23,
                        child: _heading(error ?? 'Swipe or tap the arrows', 15),
                      ),
                      Positioned(
                        left: 43,
                        top: 649,
                        width: 334,
                        height: 46,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xff2ecb00), Color(0xff00962a)],
                            ),
                            borderRadius: BorderRadius.circular(27),
                            border: Border.all(
                              color: const Color(0xffe9b24b),
                              width: 2.5,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x554c3000),
                                offset: Offset(0, 3),
                                blurRadius: 3,
                              ),
                            ],
                          ),
                          child: TextButton(
                            key: const ValueKey('explorer-continue'),
                            onPressed: saving ? null : _save,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    saving
                                        ? 'Getting ready...'
                                        : widget.initial == null
                                        ? 'Start Adventure'
                                        : 'Save Explorer',
                                    style: const TextStyle(
                                      fontFamily: 'Fredoka',
                                      fontSize: 25,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    color: Colors.white,
                                    size: 25,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ExplorerBoardPainter extends CustomPainter {
  const _ExplorerBoardPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final outer = RRect.fromRectAndRadius(
      bounds.deflate(2),
      const Radius.circular(32),
    );
    canvas.drawShadow(
      Path()..addRRect(outer),
      const Color(0xff512c00),
      6,
      false,
    );
    canvas.drawRRect(
      outer,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xffffd783),
            Color(0xffb96621),
            Color(0xffefb74e),
            Color(0xffa9581d),
          ],
          stops: [0, .35, .7, 1],
        ).createShader(bounds),
    );
    canvas.drawRRect(
      outer,
      Paint()
        ..color = const Color(0xffa95521)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final inner = RRect.fromRectAndRadius(
      bounds.deflate(8),
      const Radius.circular(27),
    );
    canvas.drawRRect(
      inner,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xfffff5d8), Color(0xfffffbec), Color(0xffffedc9)],
        ).createShader(bounds),
    );
    canvas.drawRRect(
      inner,
      Paint()
        ..color = const Color(0xffffd68d)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    for (final point in [
      const Offset(20, 20),
      Offset(size.width - 20, 20),
      Offset(20, size.height - 20),
      Offset(size.width - 20, size.height - 20),
    ]) {
      canvas.drawCircle(point, 4, Paint()..color = const Color(0xffba874a));
      canvas.drawLine(
        point - const Offset(2, 2),
        point + const Offset(2, 2),
        Paint()
          ..color = const Color(0xff6a421e)
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(_ExplorerBoardPainter oldDelegate) => false;
}
