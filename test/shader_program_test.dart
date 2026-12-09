import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/src/shader_program.dart';

void main() {
  // Impeller compiles a shader as it loads it, and the frame waits: the
  // shaders load with the first, not in the first frame that draws each.
  testWidgets('the first shader to load brings every shader in', (
    WidgetTester tester,
  ) async {
    // As the first glass, about to draw, loads its own.
    await tester.runAsync(() => ShaderProgram('glass.frag').load());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    for (final String name in ShaderProgram.names) {
      expect(
        ShaderProgram(name).program,
        isNotNull,
        reason: '$name loads with the first',
      );
    }
  });

  test('every shader the pubspec lists loads with the first', () {
    final List<String> lines = File('pubspec.yaml').readAsLinesSync();
    final int at = lines.indexWhere((String l) => l.trim() == 'shaders:');
    final listed = <String>[
      for (final String line
          in lines
              .skip(at + 1)
              .takeWhile((String l) => l.trimLeft().startsWith('- shaders/')))
        line.trim().substring('- shaders/'.length),
    ];
    expect(listed, isNotEmpty);
    expect(ShaderProgram.names, unorderedEquals(listed));
  });
}
