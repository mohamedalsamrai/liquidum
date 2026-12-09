// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum_example/showcase/plan.dart';

void main() {
  Future<void> pumpPlan(WidgetTester tester, DateTime today) async {
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(CupertinoApp(home: PlanPage(today: today)));
    await tester.pumpAndSettle();
  }

  testWidgets('the countdown and the dates follow the departure, and the '
      'return moves with it past itself', (WidgetTester tester) async {
    await pumpPlan(tester, DateTime(2026, 12, 9));
    expect(find.text('In 65 days'), findsOne);
    expect(find.textContaining('Feb 12 – 19'), findsOne);

    // Depart on Feb 25, after the return on the 19th.
    await tester.tap(find.bySemanticsLabel('Feb 12, 2027'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('25 February 2027'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(220, 40));
    await tester.pumpAndSettle();

    // The trip keeps its week: back on Mar 4.
    expect(find.bySemanticsLabel('Mar 4, 2027'), findsOne);
    expect(find.textContaining('Feb 25 – Mar 4'), findsOne);
    expect(find.text('In 78 days'), findsOne);
  });

  testWidgets('around the departure the countdown says so', (
    WidgetTester tester,
  ) async {
    for (final (DateTime today, String chip) in <(DateTime, String)>[
      (DateTime(2027, 2, 10), 'In 2 days'),
      (DateTime(2027, 2, 11, 23, 30), 'Tomorrow'),
      (DateTime(2027, 2, 12, 0, 10), 'Today'),
      (DateTime(2027, 2, 13), 'Departed'),
    ]) {
      await pumpPlan(tester, today);
      expect(find.text(chip), findsOne, reason: '$today');
    }
  });
}
