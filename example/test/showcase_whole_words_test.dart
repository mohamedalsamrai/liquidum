// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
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

  // How wide [word] is drawn by [text].
  double widthOf(Text text, String word) {
    final painter = TextPainter(
      text: TextSpan(text: word, style: const TextStyle().merge(style)),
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
}
