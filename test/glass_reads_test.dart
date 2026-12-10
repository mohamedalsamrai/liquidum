import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:liquidum/src/screen_anchor.dart';
import 'package:liquidum/src/shader_program.dart';

// How glass reads the screen: each read of a backdrop filter copies the
// whole screen on most GPUs, and each filter draws passes of its own.
void main() {
  // Shader filters need Impeller. Under `flutter test` a stand-in lets the
  // passes take the path they take there.
  setUp(() {
    ShaderProgram.debugFilter = (ui.FragmentShader shader) =>
        ui.ImageFilter.blur(sigmaX: 1 / 1024);
  });
  tearDown(() => ShaderProgram.debugFilter = null);

  Widget glass(Key key) =>
      Glass(key: key, child: const SizedBox(width: 60, height: 40));

  testWidgets('glass side by side in a row shares its reads of the screen', (
    WidgetTester tester,
  ) async {
    await _pumpWithShaders(
      tester,
      CupertinoApp(
        home: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              glass(const Key('a')),
              const SizedBox(width: 20),
              glass(const Key('b')),
              const SizedBox(width: 20),
              glass(const Key('c')),
            ],
          ),
        ),
      ),
    );
    final List<ScreenAnchorLayer> anchors = _anchors(tester);
    expect(anchors, hasLength(3));
    // Each draws only its glass pass, all from one read: their frost is
    // drawn before the first of them, from another.
    final List<BackdropKey?> keys = <BackdropKey?>[
      for (final ScreenAnchorLayer a in anchors) _filters(a).single.backdropKey,
    ];
    expect(keys.first, isNotNull);
    expect(keys.toSet(), hasLength(1));
    final List<ScreenSlotLayer> slots = tester.layers
        .whereType<ScreenSlotLayer>()
        .toList();
    expect(slots, hasLength(3));
    expect(slots.map((ScreenSlotLayer s) => s.parent).toSet(), hasLength(1));
    final List<Layer> order = tester.layers.toList();
    expect(
      order.indexOf(slots.first.parent!),
      lessThan(order.indexOf(anchors.first)),
    );
    // Their heavy blurs, alike, in one filter.
    final HeavyBlursLayer heavies = tester.layers
        .whereType<HeavyBlursLayer>()
        .single;
    expect(_filters(heavies), hasLength(1));
    expect(heavies.debugRegions.single.getBounds().width, greaterThan(200));
  });

  testWidgets('glass reads for itself when something it is over is painted '
      'between it and the first glass, or it is over that glass', (
    WidgetTester tester,
  ) async {
    await _pumpWithShaders(
      tester,
      CupertinoApp(
        home: Stack(
          children: <Widget>[
            Positioned(left: 0, top: 100, child: glass(const Key('first'))),
            // Painted after the first glass, under the second.
            const Positioned(
              left: 100,
              top: 100,
              child: ColoredBox(
                color: Color(0xFFFF0000),
                child: SizedBox(width: 20, height: 20),
              ),
            ),
            Positioned(left: 100, top: 100, child: glass(const Key('over'))),
            // Over the first glass.
            Positioned(left: 10, top: 110, child: glass(const Key('onFirst'))),
            // Under a decoration of its own.
            Positioned(
              left: 300,
              top: 100,
              child: DecoratedBox(
                decoration: const BoxDecoration(color: Color(0xFF00FF00)),
                child: glass(const Key('decorated')),
              ),
            ),
          ],
        ),
      ),
    );
    final List<ScreenAnchorLayer> anchors = _anchors(tester);
    expect(anchors, hasLength(4));
    // The first draws only its glass pass; each of the others its frost and
    // its glass, from reads of its own.
    expect(_filters(anchors[0]), hasLength(1));
    for (final ScreenAnchorLayer a in anchors.skip(1)) {
      final List<BackdropFilterLayer> passes = _filters(a);
      expect(passes, hasLength(3));
      expect(passes.last.backdropKey, isNull);
    }
  });

  testWidgets('glass over a backdrop, blurred alike, draws one heavy blur '
      'for all of it, where each one is, clipped as it is', (
    WidgetTester tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await _pumpWithShaders(
      tester,
      CupertinoApp(
        home: Stack(
          children: <Widget>[
            const Positioned.fill(
              child: GlassBackdrop(child: ColoredBox(color: Color(0xFF808080))),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 100,
              height: 300,
              child: ListView(
                controller: controller,
                children: <Widget>[
                  for (var i = 0; i < 3; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: Center(child: glass(Key('$i'))),
                    ),
                  // Blurred more: taller.
                  const Center(
                    child: Glass(child: SizedBox(width: 60, height: 120)),
                  ),
                  const SizedBox(height: 2000),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    final HeavyBlursLayer heavies = tester.layers
        .whereType<HeavyBlursLayer>()
        .single;
    // Two blurs, for four glass; the glass's frost draws only its light one.
    expect(_filters(heavies), hasLength(2));
    for (final ScreenSlotLayer slot
        in tester.layers.whereType<ScreenSlotLayer>()) {
      expect(_filters(slot), hasLength(1));
    }
    final Rect before = heavies.debugRegions.first.getBounds();
    expect(before.top, 100);

    // Scrolled 30 points: the first glass, half under the list's top edge,
    // is blurred within the list alone.
    controller.jumpTo(30);
    await tester.pump();
    final Rect after = heavies.debugRegions.first.getBounds();
    expect(after.top, 100);
    expect(after.bottom, before.bottom - 30);
  });

  testWidgets('a resting thumb painted opaque reads nothing behind it; a '
      'see-through or a held one does', (WidgetTester tester) async {
    Widget build(Color thumb) => CupertinoApp(
      home: Center(
        child: GlassSwitch(value: true, thumbColor: thumb, onChanged: (_) {}),
      ),
    );
    // See-through: what is behind shows in the pill.
    await _pumpWithShaders(tester, build(const Color(0x80FFFFFF)));
    expect(tester.layers.whereType<BackdropFilterLayer>(), isNotEmpty);

    // Opaque, at rest: a pill of its color.
    await tester.pumpWidget(build(const Color(0xFFFFFFFF)));
    expect(tester.layers.whereType<BackdropFilterLayer>(), isEmpty);

    // Lifted by a tap: the lens reads what is behind.
    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.byType(GlassSwitch)),
    );
    await tester.pump(const Duration(milliseconds: 16));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.layers.whereType<BackdropFilterLayer>(), isNotEmpty);
    // At rest again.
    await tester.pumpAndSettle();
    expect(tester.layers.whereType<BackdropFilterLayer>(), isEmpty);
  });
}

// Pumps [widget], and again once the shaders it draws with have loaded.
Future<void> _pumpWithShaders(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(widget);
  for (var i = 0; i < 20 && _anchors(tester).isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}

List<ScreenAnchorLayer> _anchors(WidgetTester tester) =>
    tester.layers.whereType<ScreenAnchorLayer>().toList();

// The filter layers under [layer].
List<BackdropFilterLayer> _filters(ContainerLayer layer) {
  final found = <BackdropFilterLayer>[];
  for (
    Layer? child = layer.firstChild;
    child != null;
    child = child.nextSibling
  ) {
    if (child is BackdropFilterLayer) {
      found.add(child);
    }
    if (child is ContainerLayer) {
      found.addAll(_filters(child));
    }
  }
  return found;
}
