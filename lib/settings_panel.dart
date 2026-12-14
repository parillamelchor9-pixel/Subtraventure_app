import 'package:flutter/material.dart';

import 'app_audio.dart';
import 'player_profile.dart';
import 'player_setup_screen.dart';

const assets = 'assets/images/main_screen/';

/// Designed on the same 941 x 1672 canvas on every screen.
class SettingsPanel extends StatelessWidget {
  const SettingsPanel({
    super.key,
    required this.values,
    required this.onChanged,
    required this.onClose,
    required this.onSave,
  });
  final List<double> values;
  final void Function(int index, double value) onChanged;
  final VoidCallback onClose;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) => Stack(
    key: const ValueKey('settings'),
    children: [
      Positioned(
        left: 64,
        top: 313,
        width: 813,
        height: 917,
        child: Image.asset(
          '${assets}setting_ui/setting_panel.png',
          fit: BoxFit.fill,
        ),
      ),
      button(
        'Close settings',
        'setting_ui/x_button.png',
        752,
        345,
        137,
        137,
        onClose,
      ),
      volume('Sound', 0, 616, const Color.fromARGB(255, 0, 255, 8)),
      volume('Music', 1, 813, const Color(0xff00b5ff)),
      volume('Voice/Narration', 2, 1006, const Color(0xffad17ff)),
      button(
        'Save settings',
        'setting_ui/save_button.png',
        270,
        1150,
        400,
        210,
        onSave,
      ),
      Positioned(
        left: 160,
        top: 1378,
        width: 621,
        height: 156,
        child: ValueListenableBuilder<PlayerProfile?>(
          valueListenable: PlayerProfiles.current,
          builder: (context, profile, _) => Semantics(
            button: true,
            label: 'Change avatar and age',
            child: Material(
              color: const Color(0xfffff5dc),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(34),
                side: const BorderSide(color: Color(0xffd99b32), width: 3),
              ),
              elevation: 3,
              child: InkWell(
                key: const ValueKey('settings-edit-profile'),
                borderRadius: BorderRadius.circular(34),
                enableFeedback: false,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    settings: const RouteSettings(name: '/explorer'),
                    builder: (profileContext) => PlayerSetupScreen(
                      initial: profile,
                      onSaved: () => Navigator.of(profileContext).pop(),
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 106,
                        height: 106,
                        child: profile == null
                            ? const Icon(
                                Icons.face_rounded,
                                size: 80,
                                color: Color(0xff009b28),
                              )
                            : Image.asset(
                                profile.image,
                                cacheWidth: 240,
                                fit: BoxFit.contain,
                              ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Avatar & age',
                                style: TextStyle(
                                  fontFamily: 'Fredoka',
                                  fontSize: 42,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xff007c29),
                                ),
                              ),
                            ),
                            const SizedBox(height: 7),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                profile == null
                                    ? 'Choose your explorer'
                                    : '${profile.name} · ${profile.age} years old',
                                key: const ValueKey('settings-profile-summary'),
                                style: const TextStyle(
                                  fontSize: 30,
                                  color: Color(0xff542100),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 44,
                        color: Color(0xff007c29),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
  Widget volume(String label, int index, double top, Color color) => Positioned(
    left: 365,
    top: top,
    width: 390,
    height: 86,
    child: SliderTheme(
      data: SliderThemeData(
        trackHeight: 29,
        activeTrackColor: color,
        inactiveTrackColor: const Color(0xffd5b17d),
        overlayColor: const Color(0x33ffcf00),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 38),
        thumbShape: const GoldThumb(),
      ),
      child: Slider(
        key: ValueKey(label),
        value: values[index],
        semanticFormatterCallback: (value) =>
            '$label ${(value * 100).round()} percent',
        onChanged: (value) {
          onChanged(index, value);
          AppAudio.instance.previewVolumes(List.of(values)..[index] = value);
        },
      ),
    ),
  );
  Widget button(
    String label,
    String asset,
    double x,
    double y,
    double width,
    double height,
    VoidCallback onTap,
  ) => Positioned(
    left: x,
    top: y,
    width: width,
    height: height,
    child: Semantics(
      label: label,
      button: true,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          onTap: onTap,
          child: Image.asset('$assets$asset', fit: BoxFit.fill),
        ),
      ),
    ),
  );
}

class GoldThumb extends SliderComponentShape {
  const GoldThumb();
  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(58, 64);
  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final rect = Rect.fromCenter(center: center, width: 54, height: 62);
    canvas.drawOval(
      rect.shift(const Offset(0, 4)),
      Paint()..color = const Color(0x55763c00),
    );
    canvas.drawOval(rect.inflate(3), Paint()..color = const Color(0xff9b4600));
    canvas.drawOval(rect.inflate(1), Paint()..color = const Color(0xffffe77b));
    canvas.drawOval(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xffffff24), Color(0xffffc500), Color(0xffff9100)],
        ).createShader(rect),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: center + const Offset(-10, -18),
        width: 16,
        height: 9,
      ),
      Paint()..color = Colors.white,
    );
  }
}
