// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum_example/showcase/explore.dart';
import 'package:liquidum_example/showcase/search.dart';

void main() {
  testWidgets('a recently viewed place opens its page', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final query = TextEditingController();
    addTearDown(query.dispose);
    await tester.pumpWidget(CupertinoApp(home: SearchPage(query: query)));
    await tester.pumpAndSettle();
    // The first recently viewed photo: Cinque Terre's.
    await tester.tap(find.text('Cinque Terre').first);
    await tester.pumpAndSettle();
    expect(find.byType(PlacePage), findsOneWidget);
    expect(
      tester.widget<PlacePage>(find.byType(PlacePage)).place.name,
      'Cinque Terre',
    );
  });
}
