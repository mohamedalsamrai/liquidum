// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum_example/showcase/plan.dart';

void main() {
  Future<void> pumpPlan(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const CupertinoApp(home: PlanPage()));
    await tester.pumpAndSettle();
  }

  // Calendar days from today to [day].
  int daysTo(DateTime day) {
    final DateTime now = DateTime.now();
    return DateTime.utc(
      day.year,
      day.month,
      day.day,
    ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  }

  testWidgets('the countdown and the dates follow the departure, and the '
      'return moves with it past itself', (WidgetTester tester) async {
    await pumpPlan(tester);
    expect(find.text('In ${daysTo(DateTime(2027, 2, 12))} days'), findsOne);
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
    expect(find.text('In ${daysTo(DateTime(2027, 2, 25))} days'), findsOne);
  });
}
