// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:liquidum/src/frame_sampler.dart';
import 'package:liquidum/src/glass_backdrop.dart';

void main() {
  testWidgets('a backdrop unchanged since its last snapshot is read without '
      'drawing it again, where it is now', (WidgetTester tester) async {
    final key = GlobalKey<GlassBackdropState>();
    Widget build(double left, Color right) => Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: <Widget>[
          Positioned(
            left: left,
            top: 0,
            width: 200,
            height: 100,
            child: GlassBackdrop(
              key: key,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const Expanded(child: ColoredBox(color: Color(0xFF000000))),
                  Expanded(child: ColoredBox(color: right)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    Future<double?> luma(Rect area) async {
      double? value;
      await tester.runAsync(() async {
        value = await key.currentState!.meanLuma(area);
      });
      return value;
    }

    await tester.pumpWidget(build(0, const Color(0xFFFFFFFF)));
    GlassBackdropState.debugSnapshotsDrawn = 0;
    const area = Rect.fromLTWH(110, 10, 80, 80);
    expect(await luma(area), closeTo(1, 0.01));
    expect(GlassBackdropState.debugSnapshotsDrawn, 1);

    // Moved, its content unchanged: read where it is now, from the same
    // snapshot (the area now lies over its black half).
    await tester.pumpWidget(build(100, const Color(0xFFFFFFFF)));
    expect(await luma(area), closeTo(0, 0.01));
    expect(GlassBackdropState.debugSnapshotsDrawn, 1);

    // Changed: drawn again.
    await tester.pumpWidget(build(100, const Color(0xFF808080)));
    expect(
      await luma(const Rect.fromLTWH(210, 10, 80, 80)),
      closeTo(0.5, 0.05),
    );
    expect(GlassBackdropState.debugSnapshotsDrawn, 2);
  });
  testWidgets('glass beside a backdrop shares its reads; glass in it, '
      'elsewhere, or over glass reads its own', (WidgetTester tester) async {
    const inside = Key('inside');
    const over1 = Key('over1');
    const over2 = Key('over2');
    const onOver1 = Key('onOver1');
    const elsewhere = Key('elsewhere');
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: GlassBackdrop(
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: SizedBox(key: inside, width: 50, height: 50),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 100,
                    top: 100,
                    child: SizedBox(key: over1, width: 50, height: 50),
                  ),
                  Positioned(
                    left: 200,
                    top: 100,
                    child: SizedBox(key: over2, width: 50, height: 50),
                  ),
                  Positioned(
                    left: 110,
                    top: 110,
                    child: SizedBox(key: onOver1, width: 20, height: 20),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 300,
              top: 300,
              child: SizedBox(key: elsewhere, width: 50, height: 50),
            ),
          ],
        ),
      ),
    );
    GlassShare? share(Key key) {
      final RenderBox box = tester.renderObject(find.byKey(key));
      return glassShareFor(box, box.localToGlobal(Offset.zero) & box.size);
    }

    expect(share(inside), isNull);
    final GlassShare? first = share(over1);
    expect(first, isNotNull);
    expect(share(over2), same(first));
    // Over glass that shares this frame.
    expect(share(onOver1), isNull);
    expect(share(elsewhere), isNull);
  });

  testWidgets('glass painting in the frame a backdrop leaves the tree shares '
      'the backdrop still under it', (WidgetTester tester) async {
    final shares = <GlassShare?>[];
    // Two pages' backdrops, the one on top popped; the glass beside them
    // paints in every frame, as moving glass does.
    Widget pages({required bool top}) => Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(
            key: Key('under'),
            child: GlassBackdrop(child: SizedBox.expand()),
          ),
          if (top)
            const Positioned.fill(
              key: Key('top'),
              child: GlassBackdrop(child: SizedBox.expand()),
            ),
          Positioned(
            key: const Key('glass'),
            left: 100,
            top: 100,
            width: 50,
            height: 50,
            child: _SharingGlass(shares),
          ),
        ],
      ),
    );

    await tester.pumpWidget(pages(top: false));
    final GlassShare? under = shares.last;
    expect(under, isNotNull);
    await tester.pumpWidget(pages(top: true));
    expect(shares.last, isNot(same(under)));
    final int painted = shares.length;
    await tester.pumpWidget(pages(top: false));
    expect(tester.takeException(), isNull);
    expect(shares, hasLength(painted + 1));
    expect(shares.last, same(under));
  });

  testWidgets('glass in a list that clips it shares, glass following a '
      "leader on its way to the backdrop's side reads its own", (
    WidgetTester tester,
  ) async {
    final inList = <GlassShare?>[];
    final inOpenList = <GlassShare?>[];
    final following = <GlassShare?>[];
    final link = LayerLink();
    Widget list(List<GlassShare?> shares, {required Clip clip}) => ListView(
      clipBehavior: clip,
      children: <Widget>[SizedBox(height: 50, child: _SharingGlass(shares))],
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: <Widget>[
            const Positioned.fill(
              child: GlassBackdrop(child: ColoredBox(color: Color(0xFF808080))),
            ),
            CompositedTransformTarget(
              link: link,
              child: const SizedBox(width: 10, height: 10),
            ),
            // A list's viewport clips its items: the frost drawn by the
            // backdrop is clipped as they are (see glass_moves_test).
            Positioned(
              left: 0,
              top: 100,
              width: 200,
              height: 100,
              child: list(inList, clip: Clip.hardEdge),
            ),
            Positioned(
              left: 200,
              top: 100,
              width: 200,
              height: 100,
              child: list(inOpenList, clip: Clip.none),
            ),
            CompositedTransformFollower(
              link: link,
              offset: const Offset(0, 300),
              child: SizedBox(
                width: 50,
                height: 50,
                child: _SharingGlass(following),
              ),
            ),
          ],
        ),
      ),
    );
    expect(inList.last, isNotNull);
    expect(inOpenList.last, isNotNull);
    // Where a follower puts it is known only as the frame is composited.
    expect(following.last, isNull);
  });

  testWidgets('glass takes the backdrop it is drawn beside: a bar the page, '
      "the page's cards a photo in it", (WidgetTester tester) async {
    final page = GlobalKey<GlassBackdropState>();
    final photo = GlobalKey<GlassBackdropState>();
    final card = <GlassShare?>[];
    final bar = <GlassShare?>[];
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: <Widget>[
            // The page: a photo, and a list of cards over it.
            Positioned.fill(
              child: GlassBackdrop(
                key: page,
                child: Stack(
                  children: <Widget>[
                    Positioned.fill(
                      child: GlassBackdrop(
                        key: photo,
                        child: const ColoredBox(color: Color(0xFF808080)),
                      ),
                    ),
                    ListView(
                      children: <Widget>[
                        SizedBox(height: 50, child: _SharingGlass(card)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // The page's bar, over the page (and the photo in it).
            Positioned(
              left: 0,
              top: 500,
              width: 200,
              height: 40,
              child: _SharingGlass(bar),
            ),
          ],
        ),
      ),
    );
    expect(card.last, isNotNull, reason: "the card shares the photo's reads");
    expect(bar.last, isNotNull, reason: "the bar shares the page's");
    expect(identical(card.last, bar.last), isFalse);

    // Its light or dark look comes from the same backdrop.
    Rect global(RenderBox box) => box.localToGlobal(Offset.zero) & box.size;
    final List<RenderBox> glass = tester
        .renderObjectList<RenderBox>(find.byType(_SharingGlass))
        .toList();
    final RenderBox cardGlass = glass.first;
    final RenderBox barGlass = glass.last;
    expect(
      glassBackdropUnder(global(cardGlass), cardGlass),
      same(photo.currentState),
    );
    expect(
      glassBackdropUnder(global(barGlass), barGlass),
      same(page.currentState),
    );
  });

  // A white backdrop ([outside]), then drawn over it a backdrop of black
  // ([around]) with glass in it, and in that one, if [inner], a backdrop
  // the glass is beside.
  Widget holding({
    required GlobalKey<GlassBackdropState> around,
    required List<GlassShare?> shares,
    GlobalKey<GlassBackdropState>? outside,
    GlobalKey<GlassBackdropState>? inner,
  }) {
    const black = ColoredBox(color: Color(0xFF000000));
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: <Widget>[
          if (outside != null)
            Positioned.fill(
              key: const ValueKey<String>('outside'),
              child: GlassBackdrop(
                key: outside,
                child: const ColoredBox(color: Color(0xFFFFFFFF)),
              ),
            ),
          Positioned.fill(
            key: const ValueKey<String>('around'),
            child: GlassBackdrop(
              key: around,
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: inner == null
                        ? black
                        : GlassBackdrop(key: inner, child: black),
                  ),
                  Positioned(
                    left: 0,
                    top: 0,
                    width: 100,
                    height: 40,
                    child: _SharingGlass(shares),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  GlassBackdropState? backdropOf(WidgetTester tester) {
    final RenderBox glass = tester.renderObject(find.byType(_SharingGlass));
    return glassBackdropUnder(
      glass.localToGlobal(Offset.zero) & glass.size,
      glass,
    );
  }

  testWidgets('glass in a backdrop takes that backdrop, not one outside it '
      'that it is drawn beside', (WidgetTester tester) async {
    final outside = GlobalKey<GlassBackdropState>();
    final around = GlobalKey<GlassBackdropState>();
    final shares = <GlassShare?>[];
    await tester.pumpWidget(
      holding(outside: outside, around: around, shares: shares),
    );
    expect(
      backdropOf(tester),
      same(around.currentState),
      reason: 'it is drawn over the black, not the white under it',
    );
    expect(shares.last, isNull, reason: 'in its backdrop, it reads its own');
  });

  testWidgets('glass in a backdrop takes that backdrop, though the one '
      'outside it was mounted after it', (WidgetTester tester) async {
    final outside = GlobalKey<GlassBackdropState>();
    final around = GlobalKey<GlassBackdropState>();
    final shares = <GlassShare?>[];
    await tester.pumpWidget(holding(around: around, shares: shares));
    // The white one comes later, though drawn under the other.
    await tester.pumpWidget(
      holding(outside: outside, around: around, shares: shares),
    );
    expect(backdropOf(tester), same(around.currentState));
    expect(shares.last, isNull);
  });

  testWidgets('glass in a backdrop takes a backdrop in it that it is drawn '
      'beside', (WidgetTester tester) async {
    final outside = GlobalKey<GlassBackdropState>();
    final around = GlobalKey<GlassBackdropState>();
    final inner = GlobalKey<GlassBackdropState>();
    final shares = <GlassShare?>[];
    await tester.pumpWidget(
      holding(outside: outside, around: around, inner: inner, shares: shares),
    );
    expect(backdropOf(tester), same(inner.currentState));
    expect(shares.last, isNotNull, reason: "it shares the inner one's reads");
  });

  testWidgets('glass reads the tab that is shown, not a tab kept out of '
      'sight', (WidgetTester tester) async {
    final tabs = GlassTabController();
    addTearDown(tabs.dispose);
    const light = Key('light');
    const dark = Key('dark');
    await tester.pumpWidget(
      CupertinoApp(
        home: GlassTabScaffold(
          controller: tabs,
          tabs: const <GlassTab>[
            GlassTab(
              icon: CupertinoIcons.sun_max,
              label: 'Light',
              page: GlassBackdrop(
                key: light,
                child: ColoredBox(color: Color(0xFFFFFFFF)),
              ),
            ),
            GlassTab(
              icon: CupertinoIcons.moon,
              label: 'Dark',
              page: GlassBackdrop(
                key: dark,
                child: ColoredBox(color: Color(0xFF000000)),
              ),
            ),
          ],
        ),
      ),
    );
    // The dark tab's page is built as it is first shown, after the light
    // one's, and kept out of sight once the light tab is shown again.
    tabs.index = 1;
    await tester.pumpAndSettle();
    tabs.index = 0;
    await tester.pumpAndSettle();
    const glass = Rect.fromLTWH(100, 100, 40, 40);
    expect(glassBackdropUnder(glass), same(tester.state(find.byKey(light))));
    // Glass over it reads it as light.
    final double? luma = await tester.runAsync<double?>(
      () => glassBackdropUnder(glass)!.meanLuma(glass),
    );
    expect(luma, closeTo(1, 0.01));
  });

  testWidgets('a backdrop under an Opacity at zero, or kept alive out of a '
      "list's view, lies under no glass", (WidgetTester tester) async {
    const faded = Key('faded');
    const kept = Key('kept');
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: <Widget>[
            const Positioned(
              left: 0,
              top: 0,
              width: 300,
              height: 300,
              child: Opacity(
                opacity: 0,
                child: GlassBackdrop(key: faded, child: SizedBox.expand()),
              ),
            ),
            Positioned(
              left: 400,
              top: 0,
              width: 300,
              height: 300,
              child: ListView(
                controller: scroll,
                children: const <Widget>[
                  _KeptAlive(
                    child: SizedBox(
                      height: 300,
                      child: GlassBackdrop(key: kept, child: SizedBox.expand()),
                    ),
                  ),
                  SizedBox(height: 3000),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    const overFaded = Rect.fromLTWH(100, 100, 20, 20);
    const overList = Rect.fromLTWH(500, 100, 20, 20);
    expect(glassBackdropUnder(overFaded), isNull);
    expect(glassBackdropUnder(overList), same(tester.state(find.byKey(kept))));
    // Scrolled out of view, the list keeps it without drawing it.
    scroll.jumpTo(1000);
    await tester.pump();
    expect(find.byKey(kept, skipOffstage: false), findsOneWidget);
    expect(glassBackdropUnder(overFaded), isNull);
    expect(glassBackdropUnder(overList), isNull);
  });

  testWidgets('a backdrop moved in the tree keeps its place under glass', (
    WidgetTester tester,
  ) async {
    final GlobalKey lower = GlobalKey();
    final GlobalKey upper = GlobalKey();
    // Two backdrops, the upper one over the left half of the lower one;
    // the lower one is moved with its key.
    Widget tree({required bool moved}) {
      final Widget backdrop = GlassBackdrop(
        key: lower,
        child: const SizedBox.expand(),
      );
      return Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: moved
                  ? Padding(padding: EdgeInsets.zero, child: backdrop)
                  : backdrop,
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 400,
              child: GlassBackdrop(key: upper, child: const SizedBox.expand()),
            ),
          ],
        ),
      );
    }

    await tester.pumpWidget(tree(moved: false));
    final State<StatefulWidget> state = tester.state(find.byKey(lower));
    await tester.pumpWidget(tree(moved: true));
    expect(tester.state(find.byKey(lower)), same(state));
    // Still under the glass where only it lies, and still under the other.
    expect(
      glassBackdropUnder(const Rect.fromLTWH(600, 100, 20, 20)),
      same(state),
    );
    expect(
      glassBackdropUnder(const Rect.fromLTWH(100, 100, 20, 20)),
      same(tester.state(find.byKey(upper))),
    );
  });
  testWidgets('on glass, GlassBrightness follows the glass, also a '
      'brightness set on it', (WidgetTester tester) async {
    final values = <double>[];
    Widget on(Brightness? brightness) => CupertinoApp(
      home: Center(
        child: Glass(
          brightness: brightness,
          child: GlassBrightness(
            builder: (BuildContext context, double dark, Widget? _) {
              values.add(dark);
              return const SizedBox(width: 60, height: 30);
            },
          ),
        ),
      ),
    );
    // Dark glass in a light app: its content is drawn for dark glass.
    await tester.pumpWidget(on(Brightness.dark));
    await tester.pumpAndSettle();
    expect(values.last, 1);
    await tester.pumpWidget(on(null));
    await tester.pumpAndSettle();
    expect(values.last, 0);
  });

  testWidgets('on glass, GlassBrightness reads no backdrop of its own', (
    WidgetTester tester,
  ) async {
    final fired = <FrameSampler>{};
    FrameSampler.debugOnSample = fired.add;
    addTearDown(() => FrameSampler.debugOnSample = null);
    // The samplers that read while a glass with [child] is drawn.
    Future<int> samplers(Widget child) async {
      fired.clear();
      await tester.pumpWidget(
        CupertinoApp(
          home: Center(child: Glass(child: child)),
        ),
      );
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      return fired.length;
    }

    final int glass = await samplers(const SizedBox(width: 60, height: 30));
    final int withContent = await samplers(
      GlassBrightness(
        builder: (BuildContext context, double dark, Widget? _) =>
            const SizedBox(width: 60, height: 30),
      ),
    );
    expect(withContent, glass);
  });

  testWidgets('glass grown past 64pt gives its content its new look', (
    WidgetTester tester,
  ) async {
    final height = ValueNotifier<double>(40);
    addTearDown(height.dispose);
    final values = <double>[];
    await tester.pumpWidget(
      CupertinoApp(
        home: Stack(
          children: <Widget>[
            const Positioned.fill(
              child: GlassBackdrop(child: ColoredBox(color: Color(0xFF000000))),
            ),
            Center(
              child: Glass(
                child: ValueListenableBuilder<double>(
                  valueListenable: height,
                  builder: (BuildContext context, double h, Widget? _) =>
                      SizedBox(
                        width: 120,
                        height: h,
                        child: GlassBrightness(
                          builder:
                              (BuildContext context, double dark, Widget? _) {
                                values.add(dark);
                                return const SizedBox.expand();
                              },
                        ),
                      ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    // Small over black, the glass reads the backdrop and turns dark.
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
    expect(values.last, 1);
    // Taller than 64pt, it keeps the system's look: light. Only its content
    // changes; the glass is not built again.
    height.value = 100;
    await tester.pumpAndSettle();
    expect(values.last, 0);
  });
}

/// Glass as it paints: it looks for the backdrop it shares its reads with,
/// and paints again in every frame.
class _SharingGlass extends LeafRenderObjectWidget {
  const _SharingGlass(this.shares);

  final List<GlassShare?> shares;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSharingGlass(shares);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    renderObject.markNeedsPaint();
  }
}

class _RenderSharingGlass extends RenderBox {
  _RenderSharingGlass(this.shares);

  final List<GlassShare?> shares;

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void paint(PaintingContext context, Offset offset) {
    shares.add(glassShareFor(this, localToGlobal(Offset.zero) & size));
  }
}

/// Kept alive by a list it is scrolled out of.
class _KeptAlive extends StatefulWidget {
  const _KeptAlive({required this.child});

  final Widget child;

  @override
  State<_KeptAlive> createState() => _KeptAliveState();
}

class _KeptAliveState extends State<_KeptAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
