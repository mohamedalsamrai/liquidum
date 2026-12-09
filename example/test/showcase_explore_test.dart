// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum_example/showcase/art.dart';
import 'package:liquidum_example/showcase/explore.dart';

void main() {
  setUp(() => savedPlaces.value = <String>{'Isle of Skye'});

  Future<void> pumpExplore(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const CupertinoApp(home: ExplorePage()));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String item) async {
    await tester.tap(find.bySemanticsLabel('Sort'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item).last);
    await tester.pumpAndSettle();
  }

  double top(WidgetTester tester, String name) =>
      tester.getTopLeft(find.text(name).first).dy;

  testWidgets('Sort > Price lists the places from the lowest price', (
    WidgetTester tester,
  ) async {
    await pumpExplore(tester);
    await choose(tester, 'Price');
    // Neuschwanstein (from $560) first, then Lisbon ($640).
    expect(top(tester, 'Neuschwanstein'), lessThan(top(tester, 'Lisbon')));
    expect(find.text('Lowest price first'), findsOneWidget);
  });

  testWidgets('Saved Only lists only the saved places', (
    WidgetTester tester,
  ) async {
    await pumpExplore(tester);
    await choose(tester, 'Saved Only');
    expect(find.text('Isle of Skye'), findsWidgets);
    expect(find.text('Norwegian Fjords'), findsNothing);
    expect(find.text('Matterhorn'), findsNothing);
  });

  testWidgets("a place saved on Explore is saved on the place's page", (
    WidgetTester tester,
  ) async {
    await pumpExplore(tester);
    await tester.tap(find.bySemanticsLabel('Save').first);
    await tester.pumpAndSettle();
    expect(savedPlaces.value, contains('Norwegian Fjords'));
    await tester.tap(find.text('Norwegian Fjords').first);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Saved'), findsWidgets);
  });

  testWidgets('at the largest text sizes a place name is whole', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 40 / 17;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpExplore(tester);
    final Finder name = find.text('Norwegian Fjords').first;
    expect(fitsWhole(tester, name, 'Norwegian'), isTrue);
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
