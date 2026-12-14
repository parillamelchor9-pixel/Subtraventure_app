import 'package:flutter/material.dart';

Future<void> showSessionHint(
  BuildContext context, {
  required String message,
  String title = 'Teacher’s hint',
  VoidCallback? onReplay,
  VoidCallback? onClose,
}) async {
  onReplay?.call();
  try {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        key: const ValueKey('session-hint-dialog'),
        backgroundColor: const Color(0xfffff8e8),
        insetPadding: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(25),
          side: const BorderSide(color: Color(0xffe4b33d), width: 3),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 430,
            maxHeight:
                (MediaQuery.sizeOf(dialogContext).height -
                        MediaQuery.paddingOf(dialogContext).vertical -
                        48)
                    .clamp(160, 720),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.lightbulb_rounded,
                      color: Color(0xffe5a600),
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontFamily: 'Fredoka',
                          fontSize: 25,
                          fontWeight: FontWeight.w600,
                          color: Color(0xff542100),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: SingleChildScrollView(
                    child: Text(
                      message,
                      key: const ValueKey('session-hint-message'),
                      style: const TextStyle(
                        fontSize: 20,
                        height: 1.4,
                        color: Color(0xff442713),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (onReplay != null)
                      IconButton(
                        tooltip: 'Replay hint',
                        onPressed: onReplay,
                        icon: const Icon(
                          Icons.volume_up_rounded,
                          color: Color(0xff007d32),
                        ),
                      ),
                    const Spacer(),
                    Flexible(
                      flex: 3,
                      child: FilledButton(
                        key: const ValueKey('close-session-hint'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xff008d35),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 12,
                          ),
                        ),
                        onPressed: () => Navigator.pop(dialogContext),
                        child: const Text(
                          'Got it!',
                          style: TextStyle(fontSize: 18),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  } finally {
    onClose?.call();
  }
}
