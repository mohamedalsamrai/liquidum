import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:liquidum/src/screen_anchor.dart';
import 'package:liquidum/src/shader_program.dart';

// Glass's light blur, cut to the 2 pixels its frost pass reaches, let text
// show through large glass. Glass that floats over content blurs it in
// full, in two passes (across, then down, composed); other glass keeps the
// one pass, which costs less.
void main() {
  // Shader filters need Impeller: under `flutter test` a stand-in draws
  // them, and notes the shader each is made from.
  final made = <(ui.FragmentShader, ui.ImageFilter)>[];
  setUp(() {
    ShaderProgram.debugFilter = (ui.FragmentShader shader) {
      final filter = ui.ImageFilter.blur(sigmaX: (made.length + 1) / 1024);
      made.add((shader, filter));
      return filter;
    };
  });
  tearDown(() {
    ShaderProgram.debugFilter = null;
    made.clear();
  });

  // The filters of the layers that are two stand-ins composed, as the
  // shaders they were made from (outer, inner).
  List<(ui.FragmentShader, ui.FragmentShader)> composed(WidgetTester tester) =>
      [
        for (final BackdropFilterLayer layer
            in tester.layers.whereType<BackdropFilterLayer>())
          for (final (ui.FragmentShader so, ui.ImageFilter outer) in made)
            for (final (ui.FragmentShader si, ui.ImageFilter inner) in made)
              if (layer.filter ==
                  ui.ImageFilter.compose(outer: outer, inner: inner))
                (so, si),
      ];

  Future<void> loadShaders(WidgetTester tester) async {
    for (
      var i = 0;
      i < 20 && tester.layers.whereType<ScreenAnchorLayer>().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
  }

  testWidgets("a sheet's glass blurs its light blur across, then down", (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      CupertinoApp(
        home: Builder(
          builder: (BuildContext context) => Center(
            child: CupertinoButton(
              onPressed: () => showGlassSheet<void>(
                context: context,
                builder: (_) => const SizedBox.expand(),
              ),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await loadShaders(tester);
    await tester.pumpAndSettle();
    final List<(ui.FragmentShader, ui.FragmentShader)> passes = composed(
      tester,
    );
    expect(passes, hasLength(1), reason: 'its frost, in two passes');
    // A shader filter reads its shader's uniforms as they are when it is
    // drawn: each pass has its own.
    expect(identical(passes.single.$1, passes.single.$2), isFalse);
  });

  testWidgets('glass as large in a page keeps its one pass', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const CupertinoApp(
        home: Center(
          child: SizedBox(
            width: 300,
            height: 300,
            child: Glass(child: SizedBox.expand()),
          ),
        ),
      ),
    );
    await loadShaders(tester);
    await tester.pump();
    expect(made, isNotEmpty);
    expect(composed(tester), isEmpty);
  });
}
