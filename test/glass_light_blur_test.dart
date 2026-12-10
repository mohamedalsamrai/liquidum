import 'dart:ui' as ui;

// ignore: deprecated_member_use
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

  // Shows what [show] presents from a page, its shaders loaded, settled.
  Future<void> present(
    WidgetTester tester,
    void Function(BuildContext context) show,
  ) async {
    await tester.pumpWidget(
      CupertinoApp(
        home: Builder(
          builder: (BuildContext context) => Center(
            child: CupertinoButton(
              onPressed: () => show(context),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await loadShaders(tester);
    await tester.pumpAndSettle();
  }

  testWidgets("an alert's glass blurs its light blur across, then down", (
    WidgetTester tester,
  ) async {
    await present(
      tester,
      (BuildContext context) =>
          showGlassAlert(context: context, title: 'Title', message: 'Text'),
    );
    expect(composed(tester), hasLength(1));
  });

  testWidgets("a popover's glass blurs its light blur across, then down", (
    WidgetTester tester,
  ) async {
    await present(
      tester,
      (BuildContext context) => showGlassPopover<void>(
        context: context,
        size: const Size(300, 300),
        builder: (_) => const SizedBox.expand(),
      ),
    );
    expect(composed(tester), hasLength(1));
  });

  testWidgets("a menu's glass blurs its light blur across, then down", (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      CupertinoApp(
        home: Center(
          child: GlassButton(
            label: 'Menu',
            menu: <GlassMenuItem>[
              GlassMenuItem(label: 'One', onPressed: () {}),
              GlassMenuItem(label: 'Two', onPressed: () {}),
            ],
          ),
        ),
      ),
    );
    await loadShaders(tester);
    await tester.tap(find.byType(GlassButton));
    await tester.pumpAndSettle();
    expect(find.text('One'), findsOneWidget);
    expect(composed(tester), hasLength(1), reason: 'the open menu');
  });

  testWidgets('a small overlay keeps its one pass, until it is drawn larger', (
    WidgetTester tester,
  ) async {
    // An edit menu: a capsule whose light blur, 0.46pt, is 1.38 pixels at
    // 3x, within the frost pass's reach; scaled up twice without painting
    // again (only its transform changes, outside its repaint boundary), it
    // is 2.76, and placed for that, it takes the two passes.
    final scale = ValueNotifier<double>(1);
    addTearDown(scale.dispose);
    await tester.pumpWidget(
      CupertinoApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: ValueListenableBuilder<double>(
            valueListenable: scale,
            builder: (BuildContext context, double s, Widget? child) =>
                Transform.scale(
                  scale: s,
                  alignment: Alignment.topLeft,
                  child: child,
                ),
            child: RepaintBoundary(
              child: SizedBox(
                width: 400,
                height: 300,
                child: GlassEditMenu(
                  anchors: const TextSelectionToolbarAnchors(
                    primaryAnchor: Offset(200, 100),
                  ),
                  items: <GlassMenuItem>[
                    GlassMenuItem(label: 'Copy', onPressed: () {}),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await loadShaders(tester);
    await tester.pumpAndSettle();
    expect(made, isNotEmpty);
    expect(composed(tester), isEmpty);

    scale.value = 2;
    await tester.pump();
    expect(composed(tester), hasLength(1));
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
