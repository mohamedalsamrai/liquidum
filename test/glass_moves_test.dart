import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:liquidum/src/bars/scroll_edge.dart';
import 'package:liquidum/src/glass.dart'
    show GlassVibrantLabel, debugOnGlassPlaced;
import 'package:liquidum/src/screen_anchor.dart';
import 'package:liquidum/src/shader_program.dart';

// The shader passes of glass, the lens, labels and the scroll edge, placed
// again in the frame what they are on moves without them painting.
void main() {
  // Shader filters need Impeller. Under `flutter test` a stand-in lets the
  // passes take the path they take there; each one is new, as a shader
  // filter is when its uniforms change.
  final created = <ui.ImageFilter>[];
  setUp(() {
    ShaderProgram.debugFilter = (ui.FragmentShader shader) {
      final ui.ImageFilter filter = ui.ImageFilter.blur(
        sigmaX: (created.length + 1) / 1024,
      );
      created.add(filter);
      return filter;
    };
  });
  tearDown(() {
    ShaderProgram.debugFilter = null;
    created.clear();
  });

  // Pumps [child] at 200 points down a list, then scrolls the list 120
  // points: each shader pass in it is placed for where it is now, with new
  // filters, in that frame.
  Future<void> expectFollowsScroll(WidgetTester tester, Widget child) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await _pumpWithShaders(
      tester,
      CupertinoApp(
        home: ListView(
          controller: controller,
          children: <Widget>[
            const SizedBox(height: 200),
            SizedBox(height: 60, child: child),
            const SizedBox(height: 2000),
          ],
        ),
      ),
    );
    final List<ScreenAnchorLayer> anchors = _anchors(tester);
    expect(anchors, isNotEmpty, reason: 'its passes are anchored');
    final List<Offset> before = <Offset>[
      for (final ScreenAnchorLayer a in anchors) _origin(a),
    ];
    final int made = created.length;

    controller.jumpTo(120);
    await tester.pump();
    final double ratio = tester.view.devicePixelRatio;
    for (var i = 0; i < anchors.length; i++) {
      expect(_origin(anchors[i]), before[i] - Offset(0, 120 * ratio));
      for (final BackdropFilterLayer layer in _filters(anchors[i])) {
        if (created.contains(layer.filter)) {
          expect(
            created.indexOf(layer.filter!),
            greaterThanOrEqualTo(made),
            reason: 'its shader filters are made again for the new place',
          );
        }
      }
    }
  }

  testWidgets('glass in a scrolled list is placed where it is', (
    WidgetTester tester,
  ) async {
    await expectFollowsScroll(
      tester,
      const Glass(child: Center(child: Text('Glass'))),
    );
  });

  testWidgets("a switch's lens in a scrolled list is placed where it is", (
    WidgetTester tester,
  ) async {
    // A see-through thumb: at rest, an opaque one reads nothing behind it
    // and has no pass to place.
    await expectFollowsScroll(
      tester,
      Center(
        child: GlassSwitch(
          value: true,
          thumbColor: const Color(0x80FFFFFF),
          onChanged: (_) {},
        ),
      ),
    );
  });

  testWidgets('a label drawing itself in a scrolled list is placed where it '
      'is', (WidgetTester tester) async {
    await expectFollowsScroll(
      tester,
      const Center(
        child: GlassVibrantLabel(
          label: 'Label',
          style: TextStyle(fontSize: 17),
        ),
      ),
    );
  });

  testWidgets('the scroll edge in a scrolled list is placed where it is', (
    WidgetTester tester,
  ) async {
    await expectFollowsScroll(
      tester,
      const ScrollEdgeEffect(
        edge: 20,
        barAbove: true,
        blur: 1,
        black: 0,
        wash: 0,
        washColor: Color(0xFFFFFFFF),
      ),
    );
  });

  testWidgets('frost that glass shares with its backdrop follows it as its '
      'list scrolls', (WidgetTester tester) async {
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
            Positioned.fill(
              // Unclipped: glass a list clips reads its own.
              child: ListView(
                controller: controller,
                clipBehavior: Clip.none,
                children: const <Widget>[
                  SizedBox(height: 200),
                  SizedBox(height: 60, child: Glass(child: SizedBox.expand())),
                  SizedBox(height: 2000),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    final ScreenSlotLayer slot = tester.layers
        .whereType<ScreenSlotLayer>()
        .single;
    expect(_slotOffset(slot), const Offset(0, 200));

    controller.jumpTo(120);
    await tester.pump();
    expect(_slotOffset(slot), const Offset(0, 80));
  });

  testWidgets('glass scrolled across the edge of a list that clips it shares '
      "its backdrop's reads, its frost clipped with it", (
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
                children: const <Widget>[
                  SizedBox(height: 50),
                  SizedBox(height: 60, child: Glass(child: SizedBox.expand())),
                  SizedBox(height: 2000),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    // Half of it above the list's top edge.
    controller.jumpTo(80);
    await tester.pump();
    final ScreenAnchorLayer anchor = _anchors(tester).single;
    expect(_filters(anchor), hasLength(1), reason: 'its glass, not its frost');
    expect(
      _origin(anchor),
      Offset(0, 100 + 50 - 80) * tester.view.devicePixelRatio,
    );
    // Its frost, drawn by the backdrop where the glass is, under the list's
    // clip there: the list's top edge, 30 points into the glass.
    final ScreenSlotLayer slot = tester.layers
        .whereType<ScreenSlotLayer>()
        .single;
    expect(_slotOffset(slot), const Offset(0, 100 + 50 - 80));
    expect(slot.debugClips, <Object>[const Rect.fromLTWH(0, 30, 800, 300)]);

    // Scrolled back into the list, under its clip all the same.
    controller.jumpTo(0);
    await tester.pump();
    expect(_slotOffset(slot), const Offset(0, 150));
    expect(slot.debugClips, <Object>[const Rect.fromLTWH(0, -50, 800, 300)]);
  });

  testWidgets('frost that glass shares under a clip by a path is clipped by '
      'it, and kept as drawn while nothing moves', (WidgetTester tester) async {
    await _pumpWithShaders(
      tester,
      CupertinoApp(
        home: Stack(
          children: <Widget>[
            const Positioned.fill(
              child: GlassBackdrop(child: ColoredBox(color: Color(0xFF808080))),
            ),
            Positioned.fill(
              child: ClipOval(
                child: ListView(
                  children: const <Widget>[
                    SizedBox(height: 200),
                    SizedBox(
                      height: 60,
                      child: Glass(child: SizedBox.expand()),
                    ),
                    SizedBox(height: 2000),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    final ScreenSlotLayer slot = tester.layers
        .whereType<ScreenSlotLayer>()
        .single;
    // The list's clip, and the oval's, around the screen: in the glass's
    // coordinates, 200 points down.
    final List<Object> clips = slot.debugClips;
    expect(
      clips.whereType<Rect>().single,
      const Rect.fromLTWH(0, -200, 800, 600),
    );
    expect(
      clips.whereType<Path>().single.getBounds(),
      const Rect.fromLTWH(0, -200, 800, 600),
    );
    await tester.pump();
    expect(_drawnAgain(slot), isFalse);
  });

  testWidgets('frost that glass shares under a clip that is scaled is clipped '
      'as the clip is drawn, and kept as drawn while nothing moves', (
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
            // The clip scaled up twice, the glass under it scaled back: the
            // glass is only moved from the backdrop, its clip is not.
            Positioned(
              left: 0,
              top: 0,
              width: 400,
              height: 300,
              child: Transform.scale(
                scale: 2,
                alignment: Alignment.topLeft,
                child: ClipRect(
                  child: Transform.scale(
                    scale: 0.5,
                    alignment: Alignment.topLeft,
                    child: const Stack(
                      children: <Widget>[
                        Positioned(
                          left: 20,
                          top: 40,
                          width: 200,
                          height: 80,
                          child: Glass(child: SizedBox.expand()),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    final ScreenSlotLayer slot = tester.layers
        .whereType<ScreenSlotLayer>()
        .single;
    // The clip, 400 by 300 points scaled twice, from where the glass is.
    final Path clip = slot.debugClips.single as Path;
    expect(clip.getBounds(), const Rect.fromLTRB(-20, -40, 780, 560));
    await tester.pump();
    expect(_drawnAgain(slot), isFalse);
  });

  testWidgets("a page's bar glass still shares the page's backdrop", (
    WidgetTester tester,
  ) async {
    await _pumpWithShaders(
      tester,
      CupertinoApp(
        home: GlassPage(
          title: 'Page',
          actions: <GlassBarItem>[
            GlassBarItem(
              icon: CupertinoIcons.add,
              semanticLabel: 'Add',
              onPressed: () {},
            ),
          ],
          child: ListView(
            children: const <Widget>[
              SizedBox(
                height: 2000,
                child: ColoredBox(color: Color(0xFF3060C0)),
              ),
            ],
          ),
        ),
      ),
    );
    expect(tester.layers.whereType<ScreenSlotLayer>(), isNotEmpty);
  });

  testWidgets('glass in a group, in a list that scrolls inside the group, is '
      'placed where it is, with its labels and clips', (
    WidgetTester tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final placed = <(List<Rect>, List<Rect>)>[];
    debugOnGlassPlaced =
        (RenderObject _, List<Rect> shapes, List<Rect> labels) =>
            placed.add((shapes, labels));
    addTearDown(() => debugOnGlassPlaced = null);
    // Four buttons, wider than the list, all built: the scroll only moves
    // them, and one pass draws them.
    await _pumpWithShaders(
      tester,
      CupertinoApp(
        home: Center(
          child: GlassGroup(
            child: SizedBox(
              width: 300,
              height: 60,
              child: ListView(
                controller: controller,
                scrollDirection: Axis.horizontal,
                children: <Widget>[
                  for (var i = 0; i < 4; i++)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: GlassButton(label: 'Item $i', onPressed: () {}),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    // The group draws the labels from the frame after it first paints.
    await tester.pump();
    await tester.pump();
    final double ratio = tester.view.devicePixelRatio;
    // The glass the list holds, in its cache too.
    List<Rect> members() {
      final Finder glass = find.byType(Glass, skipOffstage: false);
      return <Rect>[
        for (var i = 0; i < glass.evaluate().length; i++)
          _scaled(tester.getRect(glass.at(i)), ratio),
      ];
    }

    final ScreenAnchorLayer anchor = _anchors(tester).single;
    final (List<Rect> shapes, List<Rect> labels) = placed.last;
    expect(shapes, unorderedEquals(members()));
    expect(shapes, hasLength(4));
    expect(
      labels,
      hasLength(shapes.length),
      reason: 'the group draws their labels',
    );
    final int made = created.length;

    controller.jumpTo(100);
    await tester.pump();
    final Offset moved = Offset(-100 * ratio, 0);
    final (List<Rect> shapesNow, List<Rect> labelsNow) = placed.last;
    expect(shapesNow, unorderedEquals(members()));
    expect(shapesNow, <Rect>[for (final Rect r in shapes) r.shift(moved)]);
    expect(labelsNow, <Rect>[for (final Rect r in labels) r.shift(moved)]);
    for (final BackdropFilterLayer layer in _filters(anchor)) {
      if (created.contains(layer.filter)) {
        expect(
          created.indexOf(layer.filter!),
          greaterThanOrEqualTo(made),
          reason: 'its shader filters are made again for the new places',
        );
      }
    }
    // Its clips, around where its glass is now.
    final Matrix4 toScreen = anchor.debugPlacedFor!.clone()
      ..translateByDouble(-anchor.origin.dx, -anchor.origin.dy, 0, 1);
    final clips = <Rect>[
      for (Layer? l = anchor.firstChild; l != null; l = l.nextSibling)
        if (l is ClipRectLayer && l.firstChild is! GlassReadLayer)
          MatrixUtils.transformRect(toScreen, l.clipRect!),
    ];
    expect(clips, isNotEmpty);
    for (final Rect clip in clips) {
      for (final Rect shape in shapesNow) {
        expect(_covers(clip, shape), isTrue, reason: '$clip covers $shape');
      }
    }
    // Its read is taken within its glass, where that is now.
    final reads = <Rect>[
      for (Layer? l = anchor.firstChild; l != null; l = l.nextSibling)
        if (l is ClipRectLayer && l.firstChild is GlassReadLayer)
          MatrixUtils.transformRect(toScreen, l.clipRect!),
    ];
    expect(reads, hasLength(1));
    expect(
      shapesNow.any((Rect shape) => _covers(shape, reads.single)),
      isTrue,
      reason: '${reads.single} within $shapesNow',
    );

    // Still, it is kept as it was drawn.
    final int settled = created.length;
    final int placings = placed.length;
    await tester.pump();
    expect(created, hasLength(settled));
    expect(placed, hasLength(placings));
  });

  testWidgets('glass in a group, in a list that scrolls inside the group, '
      'has its heavy blur drawn where it is', (WidgetTester tester) async {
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
            Center(
              child: GlassGroup(
                child: SizedBox(
                  width: 300,
                  height: 60,
                  child: ListView(
                    controller: controller,
                    scrollDirection: Axis.horizontal,
                    children: <Widget>[
                      for (var i = 0; i < 4; i++)
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: GlassButton(
                            label: 'Item $i',
                            onPressed: () {},
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    // Around the glass, wherever it is (points).
    Rect glassBounds() {
      final Finder glass = find.byType(Glass, skipOffstage: false);
      return <Rect>[
        for (var i = 0; i < glass.evaluate().length; i++)
          tester.getRect(glass.at(i)),
      ].reduce((Rect a, Rect b) => a.expandToInclude(b));
    }

    final HeavyBlursLayer heavies = tester.layers
        .whereType<HeavyBlursLayer>()
        .single;
    final Rect before = heavies.debugRegions.single.getBounds();
    expect(_covers(before, glassBounds()), isTrue);

    // The list scrolls; the group is not painted again.
    controller.jumpTo(100);
    await tester.pump();
    final Rect after = heavies.debugRegions.single.getBounds();
    expect(after, before.shift(const Offset(-100, 0)));
    expect(_covers(after, glassBounds()), isTrue);
  });

  testWidgets('labels a glass draws, in a list that scrolls inside it, are '
      'placed where they are', (WidgetTester tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final placed = <List<Rect>>[];
    debugOnGlassPlaced =
        (RenderObject _, List<Rect> shapes, List<Rect> labels) =>
            placed.add(labels);
    addTearDown(() => debugOnGlassPlaced = null);
    await _pumpWithShaders(
      tester,
      CupertinoApp(
        home: Center(
          child: SizedBox(
            width: 300,
            height: 60,
            child: Glass(
              child: ListView(
                controller: controller,
                scrollDirection: Axis.horizontal,
                children: <Widget>[
                  for (var i = 0; i < 4; i++)
                    SizedBox(
                      width: 120,
                      child: Center(
                        child: GlassVibrantLabel(
                          label: 'Label $i',
                          style: const TextStyle(fontSize: 17),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    // The glass draws the labels from the frame after it first paints.
    await tester.pump();
    await tester.pump();
    final List<Rect> labels = placed.last;
    expect(labels, hasLength(4), reason: 'the glass draws its labels');

    controller.jumpTo(100);
    await tester.pump();
    final Offset moved = Offset(-100 * tester.view.devicePixelRatio, 0);
    expect(placed.last, <Rect>[for (final Rect r in labels) r.shift(moved)]);
  });

  testWidgets('without shader filters, glass in a group in a list that '
      'scrolls inside the group is painted again where it is', (
    WidgetTester tester,
  ) async {
    ShaderProgram.debugFilter = null;
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await _pumpWithShaders(
      tester,
      CupertinoApp(
        home: Center(
          child: GlassGroup(
            child: SizedBox(
              width: 300,
              height: 60,
              child: ListView(
                controller: controller,
                scrollDirection: Axis.horizontal,
                children: <Widget>[
                  for (var i = 0; i < 6; i++)
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: Glass(child: SizedBox(width: 60)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    Rect frost() =>
        tester.layers.whereType<ClipPathLayer>().single.clipPath!.getBounds();
    final Rect before = frost();

    controller.jumpTo(100);
    await tester.pump();
    await tester.pump();
    expect(frost(), before.shift(const Offset(-100, 0)));
  });

  testWidgets('glass behind a repaint boundary follows a transform above it', (
    WidgetTester tester,
  ) async {
    Widget build(double scale) => CupertinoApp(
      home: Center(
        child: Transform.scale(
          scale: scale,
          child: const RepaintBoundary(
            child: SizedBox(width: 100, height: 40, child: Glass()),
          ),
        ),
      ),
    );
    await _pumpWithShaders(tester, build(1));
    final ScreenAnchorLayer anchor = _anchors(tester).single;
    final double ratio = tester.view.devicePixelRatio;
    expect(_origin(anchor), const Offset(350, 280) * ratio);

    await tester.pumpWidget(build(2));
    expect(_origin(anchor), const Offset(300, 260) * ratio);
    final Matrix4 placed = anchor.debugPlacedFor!;
    expect(
      MatrixUtils.transformPoint(placed, const Offset(100, 0)) -
          _origin(anchor),
      const Offset(200, 0) * ratio,
    );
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

// The painter's origin on screen (pixels), as its passes were last placed.
Offset _origin(ScreenAnchorLayer anchor) =>
    MatrixUtils.transformPoint(anchor.debugPlacedFor!, Offset.zero);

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

// [r] in pixels, [ratio] to a point.
Rect _scaled(Rect r, double ratio) => Rect.fromLTRB(
  r.left * ratio,
  r.top * ratio,
  r.right * ratio,
  r.bottom * ratio,
);

// Whether [outer] covers [inner], to a thousandth of a pixel.
bool _covers(Rect outer, Rect inner) =>
    outer.left <= inner.left + 1e-3 &&
    outer.top <= inner.top + 1e-3 &&
    outer.right >= inner.right - 1e-3 &&
    outer.bottom >= inner.bottom - 1e-3;

// Where [slot] draws its children, in its parent's coordinates.
// Whether [slot] would be drawn again, rather than kept as it was drawn, in
// the next frame as things are now.
bool _drawnAgain(ScreenSlotLayer slot) {
  // ignore: invalid_use_of_protected_member
  slot.updateSubtreeNeedsAddToScene();
  return slot.debugSubtreeNeedsAddToScene!;
}

Offset _slotOffset(ScreenSlotLayer slot) {
  final Matrix4 m = Matrix4.identity();
  slot.applyTransform(null, m);
  return MatrixUtils.getAsTranslation(m)!;
}
