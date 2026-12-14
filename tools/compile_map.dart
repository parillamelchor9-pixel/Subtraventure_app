import 'dart:io';

import 'package:vector_graphics_compiler/vector_graphics_compiler.dart';

/// Run after editing background.svg, before refreshing the asset manifest.
void main() {
  final source = File('assets/images/map_screen/background.svg');
  final output = File('assets/images/map_screen/background.vec');
  output.writeAsBytesSync(
    encodeSvg(
      xml: source.readAsStringSync(),
      debugName: 'SubtraVenture map',
      enableClippingOptimizer: false,
      enableMaskingOptimizer: false,
      enableOverdrawOptimizer: false,
    ),
  );
  stdout.writeln('Prepared map: ${output.lengthSync()} bytes.');
}
