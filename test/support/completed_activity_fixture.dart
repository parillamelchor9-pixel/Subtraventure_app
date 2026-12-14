import 'package:flutter_test/flutter_test.dart';

/// Layout/interaction tests start with prerequisites completed. Progression
/// itself is exercised separately in session_stage_lock_test and games_test.
Future<void> completedActivityFixture(WidgetTester tester) async {
  const screens = {
    'PlaceValueScreen',
    'RegroupingScreen',
    'BuildAndRegroupIScreen',
    'QuickSubtractScreen',
  };
  final finder = find.byWidgetPredicate(
    (widget) => screens.contains(widget.runtimeType.toString()),
  );
  if (finder.evaluate().isEmpty) return;
  final dynamic state = tester.state(finder);
  state.stageAccess.observe(3);
  tester.element(finder).markNeedsBuild();
  await tester.pump();
}
