// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';

void main() {
  Widget app(Widget child) => CupertinoApp(home: Center(child: child));

  testWidgets('glass buttons have UIKit sizes', (WidgetTester tester) async {
    await tester.pumpWidget(
      app(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            GlassButton(label: 'Medium', onPressed: () {}),
            GlassButton(icon: CupertinoIcons.add, onPressed: () {}),
            GlassButton(
              label: 'Large',
              size: GlassButtonSize.large,
              onPressed: () {},
            ),
            GlassButton(
              icon: CupertinoIcons.add,
              size: GlassButtonSize.small,
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
    final List<Size> sizes = <Size>[
      for (final Element e in find.byType(Glass).evaluate())
        (e.renderObject! as RenderBox).size,
    ];
    // In English (the test's locale), as UIKit's on iOS 26.5.
    expect(sizes[0].height, closeTo(34.33, 0.01));
    expect(sizes[1].width, closeTo(34.33, 0.01));
    expect(sizes[1].height, closeTo(34.33, 0.01));
    expect(sizes[2].height, closeTo(50.33, 0.01));
    expect(sizes[3], const Size(28, 28));
  });

  testWidgets('a labeled glass button is as tall as UIKit\'s in the device '
      'language', (WidgetTester tester) async {
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    // UIKit's heights on iOS 26.5, medium and small, with a label and with
    // only an icon (which doesn't change).
    const Map<String, List<double>> heights = <String, List<double>>{
      'en': <double>[34.33, 28, 34.33],
      'ja': <double>[34.33, 28, 34.33],
      'ar': <double>[38.33, 32, 34.33],
      'vi': <double>[38.33, 32, 34.33],
      'si': <double>[36.67, 30, 34.33],
      'th': <double>[40.33, 33, 34.33],
      'hi': <double>[40.33, 33, 34.33],
      'ur': <double>[43.33, 35.67, 34.33],
    };
    for (final MapEntry<String, List<double>> e in heights.entries) {
      tester.platformDispatcher.localeTestValue = Locale(e.key);
      await tester.pumpWidget(
        app(
          Column(
            key: ValueKey<String>(e.key),
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              GlassButton(label: 'Medium', onPressed: () {}),
              GlassButton(
                label: 'Small',
                size: GlassButtonSize.small,
                onPressed: () {},
              ),
              GlassButton(icon: CupertinoIcons.add, onPressed: () {}),
            ],
          ),
        ),
      );
      final List<double> got = <double>[
        for (final Element el in find.byType(Glass).evaluate())
          (el.renderObject! as RenderBox).size.height,
      ];
      for (var i = 0; i < 3; i++) {
        expect(got[i], closeTo(e.value[i], 0.01), reason: '${e.key} #$i');
      }
    }
  });

  testWidgets('a glass button taps, and swells while pressed', (
    WidgetTester tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      app(GlassButton(label: 'Tap', onPressed: () => taps++)),
    );
    final Finder glass = find.byType(Glass);
    final Rect rest = tester.getRect(glass);
    final TestGesture gesture = await tester.startGesture(rest.center);
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    // UIKit's ultra small glass swells by 16pt along its long side.
    final RenderBox box = tester.renderObject(
      find
          .descendant(
            of: glass,
            matching: find.byWidgetPredicate(
              (Widget w) => w.runtimeType.toString() == '_GlassLabel',
            ),
          )
          .first,
    );
    final double swollen =
        MatrixUtils.transformRect(
          box.getTransformTo(null),
          Offset.zero & box.size,
        ).width /
        box.size.width;
    expect(swollen, closeTo((rest.width + 16) / rest.width, 0.01));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
    final double after =
        MatrixUtils.transformRect(
          box.getTransformTo(null),
          Offset.zero & box.size,
        ).width /
        box.size.width;
    expect(after, 1);
  });

  testWidgets('a glass button without onPressed is disabled', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      app(const GlassButton(label: 'Off', onPressed: null)),
    );
    final Finder off = find.bySemanticsLabel('Off');
    expect(off, findsOneWidget);
    expect(
      tester.getSemantics(off),
      matchesSemantics(
        label: 'Off',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
      ),
    );
    expect(tester.getSize(find.byType(Glass)).height, closeTo(34.33, 0.01));
    semantics.dispose();
  });

  testWidgets(
    'a glass button with only an icon is named by its semanticLabel',
    (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        app(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              GlassButton(
                icon: CupertinoIcons.heart,
                semanticLabel: 'Save',
                onPressed: () => taps++,
              ),
              GlassButton(
                icon: CupertinoIcons.ellipsis,
                semanticLabel: 'More',
                menu: <GlassMenuItem>[
                  GlassMenuItem(label: 'Share', onPressed: () {}),
                ],
              ),
              GlassButton(
                label: 'Buy',
                semanticLabel: 'Buy tickets',
                onPressed: () {},
              ),
            ],
          ),
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Save')),
        matchesSemantics(
          label: 'Save',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      expect(find.bySemanticsLabel('More'), findsOneWidget);
      // It reads the semanticLabel in place of the label.
      expect(find.bySemanticsLabel('Buy tickets'), findsOneWidget);
      expect(find.bySemanticsLabel('Buy'), findsNothing);

      tester.semantics.tap(find.semantics.byLabel('Save'));
      expect(taps, 1);
      semantics.dispose();
    },
  );
}
