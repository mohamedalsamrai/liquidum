import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:liquidum/src/bars/scroll_edge.dart';
import 'package:liquidum/src/glass.dart' show GlassVibrantLabel;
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
    await expectFollowsScroll(
      tester,
      Center(child: GlassSwitch(value: true, onChanged: (_) {})),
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

  testWidgets('glass scrolled across the edge of a list that clips it draws '
      'its own frost, clipped with it', (WidgetTester tester) async {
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
    expect(
      tester.layers.whereType<ScreenSlotLayer>(),
      isEmpty,
      reason: "no frost drawn by the backdrop, outside the list's clip",
    );
    final ScreenAnchorLayer anchor = _anchors(tester).single;
    expect(_filters(anchor), hasLength(3), reason: 'its frost and its glass');
    final clips = <Rect>[
      for (ContainerLayer? l = anchor.parent; l != null; l = l.parent)
        if (l is ClipRectLayer) l.clipRect!,
    ];
    expect(
      clips.map((Rect r) => r.size),
      contains(const Size(800, 300)),
      reason: "under the list's clip",
    );
    expect(
      _origin(anchor),
      Offset(0, 100 + 50 - 80) * tester.view.devicePixelRatio,
    );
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
    if (child is BackdropFilterLayer) {
      found.add(child);
    }
    if (child is ContainerLayer) {
      found.addAll(_filters(child));
    }
  }
  return found;
}

// Where [slot] draws its children, in its parent's coordinates.
Offset _slotOffset(ScreenSlotLayer slot) {
  final Matrix4 m = Matrix4.identity();
  slot.applyTransform(null, m);
  return MatrixUtils.getAsTranslation(m)!;
}
