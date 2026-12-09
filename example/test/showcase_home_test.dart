// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:liquidum_example/showcase/home.dart';

void main() {
  Future<void> pumpHome(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const CupertinoApp(home: HomePage()));
    await tester.pumpAndSettle();
  }

  // The switch on [name]'s card: on the glass that holds its name.
  Finder switchOf(String name) => find.descendant(
    of: find.ancestor(of: find.text(name), matching: find.byType(Glass)).first,
    matching: find.byType(GlassSwitch),
  );

  Future<void> flip(WidgetTester tester, Finder s) async {
    await tester.ensureVisible(s);
    await tester.tap(s);
    await tester.pumpAndSettle();
  }

  testWidgets("the chips follow the lights and the front door", (
    WidgetTester tester,
  ) async {
    await pumpHome(tester);
    // The Living Room and the Floor Lamp are on.
    expect(find.text('2 lights on'), findsOneWidget);
    expect(find.text('Locked'), findsWidgets);
    await flip(tester, switchOf('Living Room'));
    expect(find.text('1 light on'), findsOneWidget);
    await flip(tester, switchOf('Floor Lamp'));
    expect(find.text('Lights off'), findsOneWidget);
    await flip(tester, switchOf('Front Door'));
    // The chip and the door's own card.
    expect(find.text('Unlocked'), findsNWidgets(2));
  });

  testWidgets('a Living Room that is off looks off', (
    WidgetTester tester,
  ) async {
    await pumpHome(tester);
    await flip(tester, switchOf('Living Room'));
    for (final GlassSlider slider in tester.widgetList<GlassSlider>(
      find.byType(GlassSlider),
    )) {
      expect(slider.onChanged, isNull);
    }
  });

  testWidgets('a scene sets the lights and the blinds', (
    WidgetTester tester,
  ) async {
    await pumpHome(tester);
    expect(find.text('Closed'), findsOneWidget);
    await tester.tap(find.text('Day'));
    await tester.pumpAndSettle();
    expect(find.text('Lights off'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
    await tester.tap(find.text('Night'));
    await tester.pumpAndSettle();
    expect(find.text('1 light on'), findsOneWidget);
    expect(
      tester.widget<GlassSlider>(find.byType(GlassSlider).first).value,
      0.15,
    );
  });

  testWidgets('at the largest text sizes a card title is whole', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 40 / 17;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpHome(tester);
    final Finder speakers = find.text('Speakers');
    await tester.ensureVisible(speakers);
    await tester.pumpAndSettle();
    expect(fitsWhole(tester, speakers, 'Speakers'), isTrue);
  });
}

// Whether [word], drawn as [finder]'s text draws it, fits the text's width:
// broken inside it otherwise.
bool fitsWhole(WidgetTester tester, Finder finder, String word) {
  final Text text = tester.widget<Text>(finder);
  final painter = TextPainter(
    text: TextSpan(
      text: word,
      style: DefaultTextStyle.of(
        tester.element(finder),
      ).style.merge(text.style),
    ),
    textDirection: TextDirection.ltr,
    textScaler:
        text.textScaler ?? MediaQuery.textScalerOf(tester.element(finder)),
  )..layout();
  final bool fits = painter.width <= tester.getSize(finder).width + 0.5;
  painter.dispose();
  return fits;
}
