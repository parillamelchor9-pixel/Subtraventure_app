import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/build_and_regroup_i/build_and_regroup_i_screen.dart';
import 'package:subraventure_app/games/shared/idle_drag_hint.dart';

void main() {
  testWidgets(
    'Hand demonstrates exchange, each take-away, and checking without changing blocks',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: BuildAndRegroupIScreen()),
      );
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byTooltip('Next'));
        await tester.pump();
      }
      IdleDragHint guide() =>
          tester.widget<IdleDragHint>(find.byType(IdleDragHint));
      expect(guide().dragSourceKey, const ValueKey('ten:0'));
      expect(guide().dragTargetKey, const ValueKey('exchange-target'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.byKey(const ValueKey('idle-drag-hand')), findsOneWidget);
      expect(find.textContaining('61 = 6 tens + 1 one'), findsOneWidget);
      final source = find.byKey(const ValueKey('ten:2'));
      final target = find.byKey(const ValueKey('exchange-target'));
      await tester.drag(
        source,
        tester.getCenter(target) - tester.getCenter(source),
      );
      await tester.pump(const Duration(milliseconds: 600));
      for (var i = 0; i < 8; i++) {
        expect(guide().tapTargetKey, ValueKey('one:$i'));
        await tester.pump(const Duration(seconds: 2));
        expect(find.byKey(const ValueKey('idle-drag-hand')), findsOneWidget);
        expect(
          find.textContaining('${61 - i} = 5 tens + ${11 - i} ones'),
          findsOneWidget,
        );
        await tester.tap(find.byKey(ValueKey('one:$i')));
        await tester.pump();
        expect(find.byKey(const ValueKey('idle-drag-hand')), findsNothing);
      }
      expect(guide().tapTargetKey, const ValueKey('count-remaining'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.byKey(const ValueKey('idle-drag-hand')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('count-remaining')));
      await tester.pump();
      expect(guide().enabled, isFalse);
      expect(find.byKey(const ValueKey('idle-drag-hand')), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
