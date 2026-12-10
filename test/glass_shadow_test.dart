import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:liquidum/src/glass.dart' show debugShadowImagesMade;
import 'package:liquidum/src/screen_anchor.dart';
import 'package:liquidum/src/shader_program.dart';

// Glass's shadow: painted under its pass, from an image made when its
// shapes change, so that the pass covers only the glass (#28).
void main() {
  // Shader filters need Impeller. Under `flutter test` a stand-in lets the
  // passes take the path they take there.
  setUp(() {
    ShaderProgram.debugFilter = (ui.FragmentShader shader) =>
        ui.ImageFilter.blur(sigmaX: 1 / 1024);
  });
  tearDown(() => ShaderProgram.debugFilter = null);

  testWidgets('glass paints its shadow under its pass, after its read of '
      'the screen; the pass covers only the glass', (
    WidgetTester tester,
  ) async {
    await _pumpWithShaders(
      tester,
      const CupertinoApp(
        home: Center(child: Glass(child: SizedBox(width: 120, height: 60))),
      ),
    );
    final ScreenAnchorLayer anchor = _anchors(tester).single;
    final List<Layer> children = <Layer>[
      for (Layer? l = anchor.firstChild; l != null; l = l.nextSibling) l,
    ];
    // Its frost, its read, its shadow, its glass.
    final int read = children.indexWhere(
      (Layer l) => l is ClipRectLayer && l.firstChild is GlassReadLayer,
    );
    final int shadow = children.indexWhere((Layer l) => l is PictureLayer);
    final int glass = children.lastIndexWhere(
      (Layer l) =>
          l is ClipRectLayer &&
          l.firstChild is GlassPassLayer &&
          l.firstChild is! GlassReadLayer,
    );
    expect(read, isNonNegative);
    expect(shadow, greaterThan(read));
    expect(glass, greaterThan(shadow));
    // The read the glass pass reads, taken before the shadow is painted.
    final GlassReadLayer reading =
        (children[read] as ClipRectLayer).firstChild! as GlassReadLayer;
    final GlassPassLayer pass =
        (children[glass] as ClipRectLayer).firstChild! as GlassPassLayer;
    expect(reading.backdropKey, isNotNull);
    expect(pass.backdropKey, same(reading.backdropKey));
    // The pass: around the glass, not out to its shadow's reach.
    final Rect box = tester.getRect(find.byType(Glass));
    final Rect clip = (children[glass] as ClipRectLayer).clipRect!;
    expect(clip.width, lessThanOrEqualTo(box.width + 4 + 1e-6));
    expect(clip.height, lessThanOrEqualTo(box.height + 4 + 1e-6));
    // Its read: one pixel, within the glass.
    final Rect pixel = (children[read] as ClipRectLayer).clipRect!;
    expect(box.contains(pixel.center), isTrue);
    expect(pixel.width, lessThanOrEqualTo(1));
  });

  testWidgets('clear glass casts no shadow', (WidgetTester tester) async {
    await _pumpWithShaders(
      tester,
      const CupertinoApp(
        home: Center(
          child: Glass(
            style: GlassStyle.clear,
            child: SizedBox(width: 120, height: 60),
          ),
        ),
      ),
    );
    final ScreenAnchorLayer anchor = _anchors(tester).single;
    for (Layer? l = anchor.firstChild; l != null; l = l.nextSibling) {
      expect(l, isNot(isA<PictureLayer>()));
      if (l is ClipRectLayer) {
        expect(l.firstChild, isNot(isA<GlassReadLayer>()));
      }
    }
  });

  testWidgets('the shadow image is kept as glass moves, and made again '
      'when its shape changes', (WidgetTester tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final width = ValueNotifier<double>(120);
    addTearDown(width.dispose);
    await _pumpWithShaders(
      tester,
      CupertinoApp(
        home: ListView(
          controller: controller,
          children: <Widget>[
            const SizedBox(height: 100),
            Center(
              child: ValueListenableBuilder<double>(
                valueListenable: width,
                builder: (BuildContext context, double w, Widget? _) =>
                    Glass(child: SizedBox(width: w, height: 60)),
              ),
            ),
            const SizedBox(height: 2000),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final int made = debugShadowImagesMade;
    expect(made, greaterThan(0));

    // Scrolled: the same shadow, moved with the glass.
    controller.jumpTo(40);
    await tester.pump();
    controller.jumpTo(80);
    await tester.pump();
    expect(debugShadowImagesMade, made);

    // Wider: made again.
    width.value = 160;
    await tester.pump();
    expect(debugShadowImagesMade, made + 1);
  });

  testWidgets('the shadow image is kept as glass moves within its group, '
      'in a list that scrolls inside it', (WidgetTester tester) async {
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
    await tester.pumpAndSettle();
    final int made = debugShadowImagesMade;
    controller.jumpTo(40);
    await tester.pump();
    controller.jumpTo(100);
    await tester.pump();
    expect(debugShadowImagesMade, made);
  });

  testWidgets('glass melted together keeps the bulge between its shapes '
      'within its pass', (WidgetTester tester) async {
    await _pumpWithShaders(
      tester,
      const CupertinoApp(
        home: Center(
          child: GlassGroup(
            spacing: 200,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Glass(child: SizedBox(width: 60, height: 60)),
                SizedBox(width: 40),
                Glass(child: SizedBox(width: 60, height: 60)),
              ],
            ),
          ),
        ),
      ),
    );
    final ScreenAnchorLayer anchor = _anchors(tester).single;
    final Rect bounds = tester.getRect(find.byType(Row));
    final Rect clip = <Rect>[
      for (Layer? l = anchor.firstChild; l != null; l = l.nextSibling)
        if (l is ClipRectLayer &&
            l.firstChild is GlassPassLayer &&
            l.firstChild is! GlassReadLayer)
          l.clipRect!,
    ].single;
    // Their smooth union bulges out by up to a quarter of the spacing.
    expect(clip.top, lessThanOrEqualTo(bounds.top - 200 / 4));
    expect(clip.bottom, greaterThanOrEqualTo(bounds.bottom + 200 / 4));
  });

  testWidgets('the shadow image is kept as glass grows darker or lighter: '
      'it is drawn at the strength it has', (WidgetTester tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await _pumpWithShaders(
      tester,
      const CupertinoApp(
        home: Center(child: Glass(child: SizedBox(width: 120, height: 60))),
      ),
    );
    await tester.pumpAndSettle();
    final int made = debugShadowImagesMade;
    final ui.Picture? light = _shadowPicture(tester);
    expect(light, isNotNull);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(debugShadowImagesMade, made);
    expect(_shadowPicture(tester), isNot(same(light)));
  });
}

// The picture [tester]'s only glass draws its shadow with.
ui.Picture? _shadowPicture(WidgetTester tester) {
  final ScreenAnchorLayer anchor = _anchors(tester).single;
  for (Layer? l = anchor.firstChild; l != null; l = l.nextSibling) {
    if (l is PictureLayer) {
      return l.picture;
    }
  }
  return null;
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
