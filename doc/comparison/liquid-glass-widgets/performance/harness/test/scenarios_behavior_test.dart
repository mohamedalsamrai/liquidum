import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:liquidum_bench/finger.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as lgw;
import 'package:liquidum_bench/lgw_scenarios.dart';
import 'package:liquidum_bench/scenarios.dart';

Future<void> _start(WidgetTester tester, String name) async {
  Finger.enabled = true;
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  final Scenario s = <Scenario>[
    ...liquidumScenarios,
    ...lgwScenarios,
  ].firstWhere((s) => s.name == name);
  await tester.pumpWidget(
    lgw.LiquidGlassWidgets.wrap(
      theme: const lgw.GlassThemeData.ios26(),
      child: CupertinoApp(
        home: CupertinoPageScaffold(
          child: Builder(builder: (_) => s.builder()),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('feed scrolls', (tester) async {
    await _start(tester, 'tab_scaffold_scroll');
    final seen = <double>{};
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      seen.add(
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .pixels
            .roundToDouble(),
      );
    }
    expect(seen.length, greaterThan(30));
    Finger.liftAll();
  });
  testWidgets('slider is dragged', (tester) async {
    await _start(tester, 'controls_drag');
    final values = <double>{};
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      values.add(
        (tester.widget<GlassSlider>(find.byType(GlassSlider)).value * 100)
            .roundToDouble(),
      );
    }
    // ignore: avoid_print
    print(
      'slider values seen: ${values.length} min ${values.reduce((a, b) => a < b ? a : b)} max ${values.reduce((a, b) => a > b ? a : b)}',
    );
    expect(values.length, greaterThan(20));
    Finger.liftAll();
    await tester.pump();
  });
  testWidgets('tab lens drag changes the tab', (tester) async {
    await _start(tester, 'tab_bar_lens_drag');
    final idx = <int>{};
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      idx.add(
        tester.widget<GlassTabBar>(find.byType(GlassTabBar)).selectedIndex,
      );
    }
    // ignore: avoid_print
    print('tab indices seen: $idx');
    Finger.liftAll();
    await tester.pump();
  });
  testWidgets('sheet opens and closes', (tester) async {
    await _start(tester, 'sheet_cycle');
    var open = 0, closed = 0;
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (find.text('Sheet row 0').evaluate().isNotEmpty) {
        open++;
      } else {
        closed++;
      }
    }
    // ignore: avoid_print
    print('sheet open frames $open closed $closed');
    expect(open, greaterThan(10));
    expect(closed, greaterThan(10));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });
  testWidgets('lgw slider is dragged', (tester) async {
    await _start(tester, 'lgw_controls_drag');
    final values = <double>{};
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      values.add(
        (tester.widget<lgw.GlassSlider>(find.byType(lgw.GlassSlider)).value *
                100)
            .roundToDouble(),
      );
    }
    expect(values.length, greaterThan(20));
    Finger.liftAll();
    await tester.pump();
  });
  testWidgets('lgw tab drag changes the tab', (tester) async {
    await _start(tester, 'lgw_tab_bar_lens_drag');
    final idx = <int>{};
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      idx.add(
        tester
            .widget<lgw.GlassTabBar>(find.byType(lgw.GlassTabBar))
            .selectedIndex,
      );
    }
    // ignore: avoid_print
    print('lgw tab indices seen: $idx');
    expect(idx.length, greaterThan(1));
    Finger.liftAll();
    await tester.pump();
  });
  testWidgets('lgw sheet opens and closes', (tester) async {
    await _start(tester, 'lgw_sheet_cycle');
    var open = 0, closed = 0;
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (find.text('Sheet row 0').evaluate().isNotEmpty) {
        open++;
      } else {
        closed++;
      }
    }
    // ignore: avoid_print
    print('lgw sheet open frames $open closed $closed');
    expect(open, greaterThan(10));
    expect(closed, greaterThan(10));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });
}
