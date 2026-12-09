import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum_example/showcase/art.dart';

void main() {
  const style = TextStyle(fontSize: 17, fontWeight: FontWeight.w600);

  Future<Text> pump(WidgetTester tester, String text, double width) async {
    // Accessibility extra large: iOS's body text at 40pt for 17pt.
    tester.platformDispatcher.textScaleFactorTestValue = 40 / 17;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery.fromView(
          view: tester.view,
          child: Center(
            child: SizedBox(
              width: width,
              child: WholeWords(text, style: style),
            ),
          ),
        ),
      ),
    );
    return tester.widget<Text>(find.text(text));
  }

  // How wide [word] is drawn by [text] (bold with Bold Text on).
  double widthOf(Text text, String word, {bool bold = false}) {
    final painter = TextPainter(
      text: TextSpan(
        text: word,
        style: const TextStyle()
            .merge(style)
            .merge(bold ? const TextStyle(fontWeight: FontWeight.bold) : null),
      ),
      textDirection: TextDirection.ltr,
      textScaler: text.textScaler!,
    )..layout();
    final double width = painter.width;
    painter.dispose();
    return width;
  }

  testWidgets('a word wider than its space is drawn smaller, not broken', (
    WidgetTester tester,
  ) async {
    final Text text = await pump(tester, 'Speakers', 120);
    expect(widthOf(text, 'Speakers'), lessThanOrEqualTo(120.001));
    expect(text.textScaler!.scale(17), lessThan(40));
  });

  testWidgets('words that fit wrap between them, at the text size', (
    WidgetTester tester,
  ) async {
    final Text text = await pump(tester, 'Isle of Skye', 160);
    expect(text.textScaler!.scale(17), closeTo(40, 1e-9));
  });

  testWidgets('a phrase with a long word shrinks as much as the word needs', (
    WidgetTester tester,
  ) async {
    final Text text = await pump(tester, 'Norwegian Fjords', 180);
    expect(widthOf(text, 'Norwegian'), closeTo(180, 0.5));
    expect(widthOf(text, 'Fjords'), lessThan(180));
  });

  // Roboto from the Flutter SDK: the test font's glyphs are as wide bold as
  // not, so only a real font shows what Bold Text does to a word's width.
  final String? root = Platform.environment['FLUTTER_ROOT'];
  testWidgets('with Bold Text on, a word is measured bold, as it is drawn', (
    WidgetTester tester,
  ) async {
    const roboto = TextStyle(fontFamily: 'RobotoTest', fontSize: 17);
    await tester.runAsync(() async {
      final loader = FontLoader('RobotoTest');
      for (final String face in <String>['Regular', 'Bold']) {
        final Uint8List bytes = File(
          '$root/bin/cache/artifacts/material_fonts/Roboto-$face.ttf',
        ).readAsBytesSync();
        loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    });
    tester.platformDispatcher.textScaleFactorTestValue = 40 / 17;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(boldText: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery.fromView(
          view: tester.view,
          child: const Center(
            child: SizedBox(
              width: 120,
              child: WholeWords('Speakers', style: roboto),
            ),
          ),
        ),
      ),
    );
    final Text text = tester.widget<Text>(find.text('Speakers'));
    // As the Text draws it: bold.
    final painter = TextPainter(
      text: TextSpan(
        text: 'Speakers',
        style: roboto.merge(const TextStyle(fontWeight: FontWeight.bold)),
      ),
      textDirection: TextDirection.ltr,
      textScaler: text.textScaler!,
    )..layout();
    expect(painter.width, lessThanOrEqualTo(120.001));
    painter.dispose();
  }, skip: root == null);
}
