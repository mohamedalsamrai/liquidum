import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/src/glass_backdrop.dart';
import 'package:liquidum/src/screen_anchor.dart';

void main() {
  testWidgets("a backdrop's content scene leaves out the glass passes and "
      'keeps what is drawn, without touching the layers', (
    WidgetTester tester,
  ) async {
    // Inverts the colors under it, as a filter of what is behind.
    const invert = ui.ColorFilter.matrix(<double>[
      -1, 0, 0, 0, 255, //
      0, -1, 0, 0, 255, //
      0, 0, -1, 0, 255, //
      0, 0, 0, 1, 0, //
    ]);
    final root = OffsetLayer();
    final pass = GlassPassLayer()..filter = invert;
    final plain = BackdropFilterLayer(filter: invert);
    root
      ..append(
        PictureLayer(const Rect.fromLTWH(0, 0, 30, 10))
          ..picture = _picture(const Rect.fromLTWH(0, 0, 30, 10), 0xFFFF0000),
      )
      // A glass pass, and what is drawn in it: drawn without the pass.
      ..append(
        ClipRectLayer(clipRect: const Rect.fromLTWH(0, 0, 10, 10))..append(
          pass..append(
            PictureLayer(const Rect.fromLTWH(2, 2, 2, 2))
              ..picture = _picture(const Rect.fromLTWH(2, 2, 2, 2), 0xFF00FF00),
          ),
        ),
      )
      // Any other backdrop filter: drawn.
      ..append(
        ClipRectLayer(clipRect: const Rect.fromLTWH(10, 0, 10, 10))
          ..append(plain),
      )
      // The frost of glass drawn elsewhere: left out.
      ..append(
        ScreenSlotLayer()..append(
          PictureLayer(
            const Rect.fromLTWH(20, 0, 10, 10),
          )..picture = _picture(const Rect.fromLTWH(20, 0, 10, 10), 0xFF0000FF),
        ),
      );
    addTearDown(root.dispose);

    final ui.Scene scene = contentScene(
      root,
      const Rect.fromLTWH(0, 0, 30, 10),
      1,
    );
    final ByteData data = (await tester.runAsync(() async {
      final ui.Image image = await scene.toImage(30, 10);
      final ByteData? bytes = await image.toByteData();
      image.dispose();
      return bytes!;
    }))!;
    scene.dispose();
    int at(int x, int y) {
      final int i = (y * 30 + x) * 4;
      return 0xFF000000 |
          data.getUint8(i) << 16 |
          data.getUint8(i + 1) << 8 |
          data.getUint8(i + 2);
    }

    expect(at(5, 5), 0xFFFF0000, reason: 'the glass pass is left out');
    expect(at(3, 3), 0xFF00FF00, reason: 'what is drawn in it is kept');
    expect(at(15, 5), 0xFF00FFFF, reason: 'another backdrop filter is drawn');
    expect(at(25, 5), 0xFFFF0000, reason: 'the frost slot is left out');
    // Nothing was added to a scene of the layers' own.
    expect(root.engineLayer, isNull);
    expect(pass.engineLayer, isNull);
    expect(plain.engineLayer, isNull);
  });

  test("a backdrop's fingerprint changes with what it draws, and only so", () {
    PictureLayer picture(int color) =>
        PictureLayer(const Rect.fromLTWH(0, 0, 10, 10))
          ..picture = _picture(const Rect.fromLTWH(0, 0, 10, 10), color);
    final root = OffsetLayer();
    final moved = OffsetLayer();
    final PictureLayer first = picture(0xFFFF0000);
    root
      ..append(moved..append(first))
      ..append(ScreenSlotLayer()..append(picture(0xFF0000FF)));
    addTearDown(root.dispose);

    final List<Object?> before = contentFingerprint(root);
    expect(contentFingerprint(root), before);
    // Frost it leaves out changes nothing.
    (root.lastChild! as ScreenSlotLayer).append(picture(0xFF00FF00));
    expect(contentFingerprint(root), before);
    // Moved, or drawn again, it changes.
    moved.offset = const Offset(1, 0);
    final List<Object?> movedPrint = contentFingerprint(root);
    expect(movedPrint, isNot(before));
    first.picture = _picture(const Rect.fromLTWH(0, 0, 10, 10), 0xFFFF0000);
    expect(contentFingerprint(root), isNot(movedPrint));
    // A texture changes without its layer: never the same.
    root.append(
      TextureLayer(rect: const Rect.fromLTWH(0, 0, 4, 4), textureId: 1),
    );
    expect(contentFingerprint(root), isNot(contentFingerprint(root)));
  });

  test("a backdrop's fingerprint changes with a transform changed in place, "
      'and with whether a follower shows without its leader', () {
    PictureLayer picture() =>
        PictureLayer(const Rect.fromLTWH(0, 0, 10, 10))
          ..picture = _picture(const Rect.fromLTWH(0, 0, 10, 10), 0xFFFF0000);
    final transform = Matrix4.identity();
    final follower = FollowerLayer(link: LayerLink())..append(picture());
    final root = OffsetLayer()
      ..append(TransformLayer(transform: transform)..append(picture()))
      ..append(follower);
    addTearDown(root.dispose);

    final List<Object?> before = contentFingerprint(root);
    // The layer's own matrix, moved.
    transform.translateByDouble(1, 0, 0, 1);
    final List<Object?> movedPrint = contentFingerprint(root);
    expect(movedPrint, isNot(before));
    // Unlinked, it is hidden now.
    follower.showWhenUnlinked = false;
    expect(contentFingerprint(root), isNot(movedPrint));
  });

  test("a backdrop's content scene keeps an app's backdrop filters that read "
      'the screen together in one group', () {
    BackdropFilterLayer filter([BackdropKey? key]) =>
        BackdropFilterLayer(filter: ui.ImageFilter.blur(sigmaX: 2, sigmaY: 2))
          ..backdropKey = key;
    final together = BackdropKey();
    final root = OffsetLayer()
      ..append(filter(together))
      ..append(filter(together))
      ..append(filter())
      ..append(filter(BackdropKey()));
    addTearDown(root.dispose);

    final builder = _BackdropIds();
    contentScene(
      root,
      const Rect.fromLTWH(0, 0, 10, 10),
      1,
      builder: builder,
    ).dispose();
    final List<int?> ids = builder.ids;
    expect(ids, hasLength(4));
    expect(ids[0], isNotNull);
    expect(ids[1], ids[0], reason: 'read together');
    expect(ids[2], isNull, reason: 'read alone');
    expect(ids[3], allOf(isNotNull, isNot(ids[0])), reason: 'another group');

    // Read alone now: it draws differently.
    final List<Object?> before = contentFingerprint(root);
    (root.firstChild! as BackdropFilterLayer).backdropKey = null;
    expect(contentFingerprint(root), isNot(before));
  });

  testWidgets('a pass in a list item is drawn where the item is in each frame '
      'the list scrolls, without painting again', (WidgetTester tester) async {
    final log = _Log();
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ListView(
          controller: controller,
          children: <Widget>[
            const SizedBox(height: 200),
            // A layer of its own between the item's and the pass's, kept as
            // the item moves.
            ClipRect(child: SizedBox(height: 40, child: _Pass(log))),
            const SizedBox(height: 2000),
          ],
        ),
      ),
    );
    final RenderBox pass = tester.renderObject(find.byType(_Pass));
    expect(log.paints, 1);
    expect(log.drawnAt, _pixels(tester, const Offset(0, 200)));

    controller.jumpTo(120);
    await tester.pump();
    // The item is moved, not painted: its pass is placed again, and drawn
    // there in the same frame.
    expect(log.paints, 1);
    expect(pass.localToGlobal(Offset.zero), const Offset(0, 80));
    expect(log.drawnAt, _pixels(tester, const Offset(0, 80)));

    controller.jumpTo(0);
    await tester.pump();
    expect(log.paints, 1);
    expect(log.drawnAt, _pixels(tester, const Offset(0, 200)));
  });

  testWidgets('a pass behind a repaint boundary follows a transform above it '
      'in the same frame', (WidgetTester tester) async {
    final log = _Log();
    Widget build(double scale) => Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: Transform.scale(
          scale: scale,
          child: RepaintBoundary(
            child: SizedBox(width: 100, height: 40, child: _Pass(log)),
          ),
        ),
      ),
    );
    await tester.pumpWidget(build(1));
    final RenderBox pass = tester.renderObject(find.byType(_Pass));
    expect(pass.localToGlobal(Offset.zero), const Offset(350, 280));
    expect(log.drawnAt, _pixels(tester, const Offset(350, 280)));

    await tester.pumpWidget(build(2));
    expect(log.paints, 1);
    expect(pass.localToGlobal(Offset.zero), const Offset(300, 260));
    expect(log.drawnAt, _pixels(tester, const Offset(300, 260)));
    // Scaled too: 100 points across are 200 on screen.
    final Matrix4 toScreen = log.drawn.last;
    expect(
      MatrixUtils.transformPoint(toScreen, const Offset(100, 0)) - log.drawnAt,
      _pixels(tester, const Offset(200, 0)),
    );
  });

  testWidgets('frost drawn by a backdrop follows its glass in each frame the '
      'list it is in scrolls, and is not drawn while the glass is not', (
    WidgetTester tester,
  ) async {
    final log = _Log();
    final controller = ScrollController();
    addTearDown(controller.dispose);
    Widget build({required bool hidden}) => Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(
            child: GlassBackdrop(child: ColoredBox(color: Color(0xFF808080))),
          ),
          Positioned.fill(
            // Unclipped: glass a list clips reads its own.
            child: ListView(
              controller: controller,
              clipBehavior: Clip.none,
              children: <Widget>[
                const SizedBox(height: 200),
                Offstage(
                  offstage: hidden,
                  child: SizedBox(height: 40, child: _Pass(log, frost: true)),
                ),
                const SizedBox(height: 2000),
              ],
            ),
          ),
        ],
      ),
    );
    await tester.pumpWidget(build(hidden: false));
    expect(log.slot, isNotNull, reason: 'the glass shares the backdrop');
    expect(log.frostFrames, 1);
    expect(_slotOffset(log.slot!), const Offset(0, 200));
    expect(log.frostAt, _pixels(tester, const Offset(0, 200)));

    controller.jumpTo(150);
    await tester.pump();
    expect(log.paints, 1);
    expect(log.frostFrames, 2);
    expect(_slotOffset(log.slot!), const Offset(0, 50));
    expect(log.frostAt, _pixels(tester, const Offset(0, 50)));
    expect(log.drawnAt, _pixels(tester, const Offset(0, 50)));

    await tester.pumpWidget(build(hidden: true));
    expect(log.frostFrames, 2);
  });

  testWidgets('a pass that did not move is kept as drawn in frames that '
      'change something else', (WidgetTester tester) async {
    final log = _Log();
    final color = ValueNotifier<Color>(const Color(0xFF000000));
    addTearDown(color.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: <Widget>[
            RepaintBoundary(
              child: SizedBox(width: 100, height: 40, child: _Pass(log)),
            ),
            RepaintBoundary(
              child: ValueListenableBuilder<Color>(
                valueListenable: color,
                builder: (BuildContext context, Color value, Widget? child) =>
                    SizedBox(
                      width: 100,
                      height: 40,
                      child: ColoredBox(color: value),
                    ),
              ),
            ),
          ],
        ),
      ),
    );
    final int frames = log.anchorFrames;
    final int drawn = log.drawn.length;

    color.value = const Color(0xFFFFFFFF);
    await tester.pump();
    expect(log.anchorFrames, frames);
    expect(log.drawn.length, drawn);
  });

  testWidgets('a pass under a CompositedTransformFollower is drawn where '
      'its leader moved, in the same frame', (WidgetTester tester) async {
    final log = _Log();
    final link = LayerLink();
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: <Widget>[
            ListView(
              controller: controller,
              children: <Widget>[
                const SizedBox(height: 200),
                CompositedTransformTarget(
                  link: link,
                  child: const SizedBox(height: 40),
                ),
                const SizedBox(height: 2000),
              ],
            ),
            CompositedTransformFollower(
              link: link,
              showWhenUnlinked: false,
              // A layer of its own between the follower's and the pass's,
              // kept as the follower moves.
              child: RepaintBoundary(
                child: SizedBox(width: 100, height: 40, child: _Pass(log)),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(log.drawnAt, _pixels(tester, const Offset(0, 200)));

    controller.jumpTo(120);
    await tester.pump();
    expect(log.paints, 1);
    expect(log.drawnAt, _pixels(tester, const Offset(0, 80)));
  });
}

// [logical], in the screen's physical pixels.
Offset _pixels(WidgetTester tester, Offset logical) =>
    logical * tester.view.devicePixelRatio;

// Where [slot] draws its children, in its parent's coordinates.
Offset _slotOffset(ScreenSlotLayer slot) {
  final Matrix4 m = Matrix4.identity();
  slot.applyTransform(null, m);
  return MatrixUtils.getAsTranslation(m)!;
}

class _Log {
  int paints = 0;

  /// How many frames drew the pass's anchor (kept frames don't).
  int anchorFrames = 0;

  /// The placements its pass was drawn with, frame by frame: from the
  /// pass's coordinates to the screen's pixels.
  final List<Matrix4> drawn = <Matrix4>[];

  /// The pass's origin on screen (pixels), as last drawn.
  Offset get drawnAt => MatrixUtils.transformPoint(drawn.last, Offset.zero);

  /// The placements its frost was drawn with.
  final List<Matrix4> frost = <Matrix4>[];

  /// The frost's origin on screen (pixels), as last drawn.
  Offset get frostAt => MatrixUtils.transformPoint(frost.last, Offset.zero);

  ScreenSlotLayer? slot;

  /// How many frames drew the frost.
  int frostFrames = 0;
}

// Stands in for glass (which draws through shader filters, not available in
// tests). As glass's, its pass is a layer under a clip under its anchor,
// placed for where it is on screen; with [frost], the backdrop under it
// draws a second one, its frost.
class _Pass extends LeafRenderObjectWidget {
  const _Pass(this.log, {this.frost = false});

  final _Log log;
  final bool frost;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPass(log, frost: frost);
}

class _RenderPass extends RenderBox {
  _RenderPass(this.log, {required this.frost});

  final _Log log;
  final bool frost;
  final LayerHandle<_CountedAnchor> _anchor = LayerHandle<_CountedAnchor>();
  final LayerHandle<ClipRectLayer> _clip = LayerHandle<ClipRectLayer>();
  final LayerHandle<_Placed> _pass = LayerHandle<_Placed>();
  final LayerHandle<ScreenSlotLayer> _slot = LayerHandle<ScreenSlotLayer>();
  final LayerHandle<ClipRectLayer> _slotClip = LayerHandle<ClipRectLayer>();
  final LayerHandle<_Placed> _frost = LayerHandle<_Placed>();

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    log.paints++;
    final _Placed pass = _pass.layer ??= _Placed(log.drawn.add);
    final _Placed frostPass = _frost.layer ??= _Placed(log.frost.add);
    void place(Matrix4 toScreen) {
      pass.at = toScreen;
      frostPass.at = toScreen;
    }

    final double ratio = RendererBinding
        .instance
        .renderViews
        .first
        .configuration
        .devicePixelRatio;
    final Matrix4 toScreen = Matrix4.diagonal3Values(ratio, ratio, 1)
      ..multiply(getTransformTo(null));
    place(toScreen);
    final ScreenAnchorLayer anchor = (_anchor.layer ??= _CountedAnchor(log))
      ..origin = offset
      ..onPlace = place
      ..placedFor(toScreen);
    context.pushLayer(anchor, (PaintingContext context, Offset offset) {
      _clip.layer = context.pushClipRect(true, offset, offset & size, (
        PaintingContext context,
        Offset offset,
      ) {
        context.pushLayer(pass, (PaintingContext context, Offset offset) {
          context.canvas.drawRect(offset & size, Paint());
        }, offset);
      }, oldLayer: _clip.layer);
    }, offset);
    if (!frost) {
      return;
    }
    final GlassShare? share = glassShareFor(
      this,
      MatrixUtils.transformRect(getTransformTo(null), Offset.zero & size),
    );
    if (share == null) {
      return;
    }
    final ScreenSlotLayer slot = (_slot.layer ??= ScreenSlotLayer())
      ..anchor = anchor;
    if (!slot.hasChildren) {
      final ClipRectLayer clip = _slotClip.layer ??= ClipRectLayer(
        clipRect: Offset.zero & size,
      );
      slot
        ..append(_Frames(log))
        ..append(clip);
      clip.append(frostPass);
    }
    if (!identical(slot.parent, share.frosts)) {
      slot.remove();
      share.frosts.append(slot);
    }
    log.slot = slot;
  }

  @override
  void dispose() {
    _slot.layer?.remove();
    _slot.layer = null;
    _slotClip.layer = null;
    _frost.layer = null;
    _pass.layer = null;
    _clip.layer = null;
    _anchor.layer = null;
    super.dispose();
  }
}

// A pass's layer, as a shader filter's: it draws (as engine layers do) what
// it was last placed with, and keeps its engine layer while that is
// unchanged.
class _Placed extends ContainerLayer {
  _Placed(this.onDrawn);

  final void Function(Matrix4 at) onDrawn;

  Matrix4 _at = Matrix4.identity();
  set at(Matrix4 value) {
    if (value != _at) {
      _at = value;
      markNeedsAddToScene();
    }
  }

  @override
  void addToScene(ui.SceneBuilder builder) {
    onDrawn(_at);
    final ui.EngineLayer? old = engineLayer;
    engineLayer = builder.pushOffset(
      0,
      0,
      oldLayer: old is ui.OffsetEngineLayer ? old : null,
    );
    addChildrenToScene(builder);
    builder.pop();
  }
}

// Counts the frames the slot draws in.
class _Frames extends ContainerLayer {
  _Frames(this.log);

  final _Log log;

  @override
  void addToScene(ui.SceneBuilder builder) {
    log.frostFrames++;
    super.addToScene(builder);
  }
}

// An anchor that counts the frames it is drawn in.
class _CountedAnchor extends ScreenAnchorLayer {
  _CountedAnchor(this.log);

  final _Log log;

  @override
  void addToScene(ui.SceneBuilder builder) {
    log.anchorFrames++;
    super.addToScene(builder);
  }
}

// A picture of [rect] filled with [color].
ui.Picture _picture(Rect rect, int color) {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(rect, Paint()..color = Color(color));
  return recorder.endRecording();
}

// Builds a scene as a scene builder does, noting the backdrop id of each
// backdrop filter it is given.
class _BackdropIds implements ui.SceneBuilder {
  final ui.SceneBuilder _builder = ui.SceneBuilder();
  final List<int?> ids = <int?>[];

  @override
  ui.BackdropFilterEngineLayer pushBackdropFilter(
    ui.ImageFilter filter, {
    BlendMode blendMode = BlendMode.srcOver,
    ui.BackdropFilterEngineLayer? oldLayer,
    int? backdropId,
  }) {
    ids.add(backdropId);
    return _builder.pushBackdropFilter(
      filter,
      blendMode: blendMode,
      backdropId: backdropId,
    );
  }

  @override
  ui.TransformEngineLayer pushTransform(
    Float64List matrix4, {
    ui.TransformEngineLayer? oldLayer,
  }) => _builder.pushTransform(matrix4);

  @override
  void pop() => _builder.pop();

  @override
  ui.Scene build() => _builder.build();

  // The scene in the test needs no more.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
