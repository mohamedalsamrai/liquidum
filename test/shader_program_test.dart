import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/src/shader_program.dart';

void main() {
  // Impeller compiles a shader as it loads it, and the frame waits: the glass
  // shaders load with the first, not in the first frame that draws each.
  testWidgets('the first shader to load brings every glass shader in', (
    WidgetTester tester,
  ) async {
    // As the first glass, about to draw, loads its own.
    await tester.runAsync(() => ShaderProgram('glass.frag').load());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    for (final name in <String>[
      'glass.frag',
      'backdrop.frag',
      'vibrant.frag',
      'lens.frag',
      'scroll_edge.frag',
      'popover_shadow.frag',
    ]) {
      expect(
        ShaderProgram(name).program,
        isNotNull,
        reason: '$name loads with the first',
      );
    }
  });
}
