import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/src/bars/scroll_edge.dart';
import 'package:liquidum/src/shader_program.dart';

void main() {
  // Sampled a sigma apart, the blur showed sharp content (text) again and
  // again on a grid of samples. It now samples densely, in two passes.
  testWidgets('the scroll edge blurs in two passes, across then down, each '
      'from its own shader', (WidgetTester tester) async {
    // Shader filters need Impeller: under `flutter test` a stand-in draws
    // them, and notes the shader each is made from.
    final made = <(ui.FragmentShader, ui.ImageFilter)>[];
    ShaderProgram.debugFilter = (ui.FragmentShader shader) {
      final filter = ui.ImageFilter.blur(sigmaX: (made.length + 1) / 1024);
      made.add((shader, filter));
      return filter;
    };
    addTearDown(() => ShaderProgram.debugFilter = null);
    await tester.pumpWidget(
      const ScrollEdgeEffect(
        edge: 20,
        barAbove: true,
        blur: 1,
        black: 0,
        wash: 0,
        washColor: Color(0xFFFFFFFF),
      ),
    );
    for (var i = 0; i < 20 && made.isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    expect(made, hasLength(greaterThanOrEqualTo(2)));
    // The last two made: the pass down (outer), then the pass across.
    final (ui.FragmentShader down, ui.ImageFilter outer) =
        made[made.length - 2];
    final (ui.FragmentShader across, ui.ImageFilter inner) = made.last;
    final BackdropFilterLayer layer = tester.layers
        .whereType<BackdropFilterLayer>()
        .single;
    expect(layer.filter, ui.ImageFilter.compose(outer: outer, inner: inner));
    // A shader filter reads its shader's uniforms as they are when it is
    // drawn: one shader for both would make both passes the same.
    expect(identical(down, across), isFalse);
  });
}
