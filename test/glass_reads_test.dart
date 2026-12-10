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

  testWidgets('glass reads nothing from before what it is over was painted: '
      'not over something painted after the first glass, nor over it', (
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
    BackdropKey? read(ScreenAnchorLayer a) => _filters(a).last.backdropKey;
    final BackdropKey? first = read(anchors[0]);
    expect(first, isNotNull);
    // Neither shares the first glass's read, taken before the box and the
    // first glass were drawn. (They may share one of their own, taken
    // after both: its frost is drawn after the first glass.)
    expect(read(anchors[1]), isNot(first));
    expect(read(anchors[2]), isNot(first));
    final List<Layer> order = tester.layers.toList();
    for (final ScreenSlotLayer slot
        in tester.layers.whereType<ScreenSlotLayer>()) {
      if (identical(slot.anchor, anchors[1]) ||
          identical(slot.anchor, anchors[2])) {
        expect(order.indexOf(slot), greaterThan(order.indexOf(anchors[0])));
      }
    }
    // Under a decoration of its own, it reads for itself.
    expect(_filters(anchors[3]), hasLength(3));
    expect(_readsAlone(anchors, anchors[3]), isTrue);
  });

  testWidgets('glass in different items of a list shares its reads', (
    WidgetTester tester,
  ) async {
    await _pumpWithShaders(
      tester,
      CupertinoApp(
        home: ListView(
          children: <Widget>[
            SizedBox(
              height: 100,
              child: Stack(
                children: <Widget>[
                  Positioned(left: 10, top: 10, child: glass(const Key('a'))),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: <Widget>[
                glass(const Key('b')),
                const SizedBox(width: 20),
                glass(const Key('c')),
              ],
            ),
          ],
        ),
      ),
    );
    final List<ScreenAnchorLayer> anchors = _anchors(tester);
    expect(anchors, hasLength(3));
    final Set<BackdropKey?> reads = <BackdropKey?>{
      for (final ScreenAnchorLayer a in anchors) _filters(a).single.backdropKey,
    };
    expect(reads, hasLength(1));
    expect(reads.single, isNotNull);
  });

  testWidgets('glass under a fill of its own, under something moved over it, '
      'or in a group drawing two sets of passes reads for itself', (
    WidgetTester tester,
  ) async {
    await _pumpWithShaders(
      tester,
      CupertinoApp(
        home: Stack(
          children: <Widget>[
            Positioned(left: 0, top: 100, child: glass(const Key('first'))),
            // Laid out at 0, painted at 100: under the second.
            Positioned(
              left: 0,
              top: 100,
              child: Transform.translate(
                offset: const Offset(100, 0),
                child: const ColoredBox(
                  color: Color(0xFFFF0000),
                  child: SizedBox(width: 20, height: 20),
                ),
              ),
            ),
            Positioned(left: 100, top: 100, child: glass(const Key('moved'))),
            Positioned(
              left: 200,
              top: 100,
              child: ColoredBox(
                color: const Color(0xFF00FF00),
                child: glass(const Key('filled')),
              ),
            ),
            // Regular glass and clear glass: two sets of passes.
            Positioned(
              left: 0,
              top: 300,
              child: GlassGroup(
                child: Row(
                  children: <Widget>[
                    glass(const Key('regular')),
                    const SizedBox(width: 40),
                    const Glass(
                      style: GlassStyle.clear,
                      child: SizedBox(width: 60, height: 40),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    final List<ScreenAnchorLayer> anchors = _anchors(tester);
    expect(anchors, hasLength(5));
    BackdropKey? read(ScreenAnchorLayer a) => _filters(a).last.backdropKey;
    // Not the first glass's read, taken before the box was drawn under it.
    expect(read(anchors[1]), isNot(read(anchors[0])));
    // Its own reads.
    for (final ScreenAnchorLayer a in anchors.skip(2)) {
      expect(_filters(a), hasLength(3));
      expect(_readsAlone(anchors, a), isTrue);
    }
  });

  testWidgets('glass sharing with glass no longer drawn, or drawn under a '
      'clip of its own, reads for itself in that frame, and then', (
    WidgetTester tester,
  ) async {
    final hidden = ValueNotifier<bool>(false);
    addTearDown(hidden.dispose);
    await _pumpWithShaders(
      tester,
      CupertinoApp(
        home: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ValueListenableBuilder<bool>(
                valueListenable: hidden,
                builder: (BuildContext context, bool h, Widget? child) =>
                    Offstage(offstage: h, child: child),
                child: glass(const Key('a')),
              ),
              const SizedBox(width: 20),
              // Kept as drawn while the first glass leaves.
              RepaintBoundary(child: glass(const Key('b'))),
            ],
          ),
        ),
      ),
    );
    // Its frost is drawn before it, cut only where it is: by itself, or in
    // a slot drawn first and under no clip it isn't under.
    void expectFrostFor(ScreenAnchorLayer anchor) {
      if (_filters(anchor).length == 3) {
        return;
      }
      final ScreenSlotLayer slot = tester.layers
          .whereType<ScreenSlotLayer>()
          .singleWhere((ScreenSlotLayer s) => identical(s.anchor, anchor));
      expect(slot.attached, isTrue);
      expect(drawnBefore(slot, anchor), isTrue);
      expect(clippedApart(slot, anchor), isFalse);
    }

    expect(_anchors(tester), hasLength(2));
    expect(_filters(_anchors(tester).last), hasLength(1));
    hidden.value = true;
    await tester.pump();
    expect(_anchors(tester), hasLength(1));
    expectFrostFor(_anchors(tester).single);
    await tester.pump();
    await tester.pump();
    expectFrostFor(_anchors(tester).single);
    expect(tester.binding.hasScheduledFrame, isFalse);

    // The first glass under a clip the other isn't under (a stack's, as it
    // overflows): the frost it draws for both would be cut.
    await _pumpWithShaders(
      tester,
      CupertinoApp(
        home: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(
                width: 60,
                height: 40,
                child: Stack(
                  children: <Widget>[
                    const Positioned(
                      left: -10,
                      top: 0,
                      child: SizedBox(width: 200, height: 4),
                    ),
                    glass(const Key('clipped')),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              glass(const Key('beside')),
            ],
          ),
        ),
      ),
    );
    // As it is first composited, and once it has painted again.
    expectFrostFor(_anchors(tester).last);
    await tester.pump();
    await tester.pump();
    expectFrostFor(_anchors(tester).last);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('glass that read for itself while the glass drawing its frost '
      'was not drawn shares again once it is', (WidgetTester tester) async {
    final hidden = ValueNotifier<bool>(false);
    addTearDown(hidden.dispose);
    await _pumpWithShaders(
      tester,
      CupertinoApp(
        home: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // Its place kept: the other is not laid out, or painted,
              // again.
              SizedBox(
                width: 60,
                height: 40,
                child: ValueListenableBuilder<bool>(
                  valueListenable: hidden,
                  builder: (BuildContext context, bool h, Widget? child) =>
                      Offstage(offstage: h, child: child),
                  child: glass(const Key('a')),
                ),
              ),
              const SizedBox(width: 20),
              RepaintBoundary(child: glass(const Key('b'))),
            ],
          ),
        ),
      ),
    );
    final BackdropKey? shared = _readOf(_anchors(tester).first);
    expect(shared, isNotNull);
    expect(_readOf(_anchors(tester).last), shared);
    hidden.value = true;
    await tester.pump();
    await tester.pump();
    expect(_readOf(_anchors(tester).single), isNot(shared));

    // Back, and drawn: the next time it paints, it shares again.
    hidden.value = false;
    await tester.pump();
    tester.renderObject(find.byKey(const Key('b'))).markNeedsPaint();
    await tester.pump();
    expect(_anchors(tester), hasLength(2));
    expect(_readOf(_anchors(tester).last), shared);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('glass under the shadow of a box painted after the first '
      'glass, or after a painter, reads for itself', (
    WidgetTester tester,
  ) async {
    await _pumpWithShaders(
      tester,
      CupertinoApp(
        home: Stack(
          children: <Widget>[
            Positioned(left: 0, top: 100, child: glass(const Key('first'))),
            // Laid out at 100, its shadow at 200: under the second.
            const Positioned(
              left: 100,
              top: 100,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  boxShadow: <BoxShadow>[
                    BoxShadow(color: Color(0xFFFF0000), offset: Offset(100, 0)),
                  ],
                ),
                child: SizedBox(width: 20, height: 20),
              ),
            ),
            Positioned(left: 200, top: 100, child: glass(const Key('shadow'))),
            // Wherever it paints.
            Positioned(
              left: 0,
              top: 300,
              child: CustomPaint(
                painter: _Dot(),
                child: const SizedBox(width: 4, height: 4),
              ),
            ),
            Positioned(left: 300, top: 300, child: glass(const Key('painter'))),
          ],
        ),
      ),
    );
    final List<ScreenAnchorLayer> anchors = _anchors(tester);
    expect(anchors, hasLength(3));
    // Not the reads of the glass before it, taken before the shadow or the
    // painter was drawn.
    expect(_shares(anchors[1], anchors[0]), isFalse);
    expect(_shares(anchors[2], anchors[0]), isFalse);
    expect(_shares(anchors[2], anchors[1]), isFalse);
  });

  testWidgets('glass moved over other glass sharing without painting reads '
      'for itself in that frame', (WidgetTester tester) async {
    final shift = ValueNotifier<double>(0);
    addTearDown(shift.dispose);
    await _pumpWithShaders(
      tester,
      CupertinoApp(
        home: Stack(
          children: <Widget>[
            // Neither paints as the other moves.
            Positioned(
              left: 0,
              top: 100,
              child: RepaintBoundary(child: glass(const Key('first'))),
            ),
            // Moved by a transform above it, kept as drawn: not laid out,
            // or painted, again.
            Positioned(
              left: 200,
              top: 100,
              child: ValueListenableBuilder<double>(
                valueListenable: shift,
                builder: (BuildContext context, double dx, Widget? child) =>
                    Transform.translate(offset: Offset(dx, 0), child: child),
                child: RepaintBoundary(child: glass(const Key('moved'))),
              ),
            ),
          ],
        ),
      ),
    );
    // Shown in full: neither paints again on its own.
    await tester.pumpAndSettle();
    expect(_shares(_anchors(tester).last, _anchors(tester).first), isTrue);

    // Over the first glass now: its own reads, in that frame and after.
    shift.value = -180;
    await tester.pump();
    expect(_shares(_anchors(tester).last, _anchors(tester).first), isFalse);
    await tester.pump();
    expect(_shares(_anchors(tester).last, _anchors(tester).first), isFalse);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a resting thumb takes its color for the appearance it is in', (
    WidgetTester tester,
  ) async {
    Widget build(Brightness brightness) => MediaQuery(
      data: MediaQueryData(platformBrightness: brightness),
      child: CupertinoApp(
        home: Center(
          child: GlassSwitch(
            value: true,
            // Opaque in the light, see-through in the dark.
            thumbColor: const CupertinoDynamicColor.withBrightness(
              color: Color(0xFFFFFFFF),
              darkColor: Color(0x80FFFFFF),
            ),
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await _pumpWithShaders(tester, build(Brightness.dark));
    expect(tester.layers.whereType<BackdropFilterLayer>(), isNotEmpty);
    await tester.pumpWidget(build(Brightness.light));
    await tester.pumpAndSettle();
    expect(tester.layers.whereType<BackdropFilterLayer>(), isEmpty);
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

  testWidgets('glass over a backdrop under a smooth clip of its own has its '
      'heavy blur clipped as smooth, apart from glass blurred alike', (
    WidgetTester tester,
  ) async {
    await _pumpWithShaders(
      tester,
      CupertinoApp(
        home: Stack(
          children: <Widget>[
            const Positioned.fill(
              child: GlassBackdrop(child: ColoredBox(color: Color(0xFF808080))),
            ),
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  glass(const Key('a')),
                  const SizedBox(width: 20),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: glass(const Key('b')),
                  ),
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
    final List<ClipPathLayer> clips = <ClipPathLayer>[
      for (Layer? l = heavies.firstChild; l != null; l = l.nextSibling)
        if (l.parent != null) (l as ClipRectLayer).firstChild! as ClipPathLayer,
    ];
    // One blur, in two filters: each clipped as its glass is.
    expect(_filters(heavies), hasLength(2));
    expect(
      clips.map((ClipPathLayer c) => c.clipBehavior),
      unorderedEquals(<Clip>[Clip.hardEdge, Clip.antiAlias]),
    );
    final Rect clipped = tester.getRect(find.byKey(const Key('b')));
    final ClipPathLayer smooth = clips.firstWhere(
      (ClipPathLayer c) => c.clipBehavior == Clip.antiAlias,
    );
    final Rect bounds = smooth.clipPath!.getBounds();
    expect(bounds.left, moreOrLessEquals(clipped.left));
    expect(bounds.right, moreOrLessEquals(clipped.right));
    // Its corners, rounded.
    expect(smooth.clipPath!.contains(clipped.topLeft.translate(1, 1)), isFalse);
    expect(smooth.clipPath!.contains(clipped.center), isTrue);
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

// Pumps [widget], with the shaders it draws with loaded first.
Future<void> _pumpWithShaders(WidgetTester tester, Widget widget) async {
  await tester.runAsync(
    () => Future.wait(<Future<void>>[
      for (final String name in ShaderProgram.names) ShaderProgram(name).load(),
    ]),
  );
  await tester.pumpWidget(widget);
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
    if (child is BackdropFilterLayer && child is! GlassReadLayer) {
      found.add(child);
    }
    if (child is ContainerLayer) {
      found.addAll(_filters(child));
    }
  }
  return found;
}

// The read of the screen [anchor]'s glass pass shares: null when it reads
// for itself.
BackdropKey? _readOf(ScreenAnchorLayer anchor) =>
    _filters(anchor).last.backdropKey;

// Whether [a]'s glass reads the screen for itself: none of [anchors]'
// other glass passes reads what it does.
bool _readsAlone(List<ScreenAnchorLayer> anchors, ScreenAnchorLayer a) =>
    _readOf(a) == null ||
    anchors.every(
      (ScreenAnchorLayer b) => identical(a, b) || _readOf(b) != _readOf(a),
    );

// Whether [a]'s glass shares the read of [b]'s.
bool _shares(ScreenAnchorLayer a, ScreenAnchorLayer b) =>
    _readOf(a) != null && _readOf(a) == _readOf(b);

// Paints a dot where it is.
class _Dot extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawCircle(Offset.zero, 2, Paint());

  @override
  bool shouldRepaint(_Dot oldDelegate) => false;
}
