import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> dragPlaceValueBlock(
  WidgetTester tester, {
  required bool ten,
  bool returnToTray = false,
}) async {
  final unit = ten ? 'ten' : 'one';
  final source = find.byKey(
    ValueKey('${returnToTray ? 'placed' : 'source'}-$unit:0'),
  );
  final destination = find.byKey(
    ValueKey(
      returnToTray
          ? 'return-$unit-tray'
          : ten
          ? 'tens-column'
          : 'ones-column',
    ),
  );
  await tester.drag(
    source,
    tester.getCenter(destination) - tester.getCenter(source),
  );
  await tester.pump(const Duration(milliseconds: 200));
}
