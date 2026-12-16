import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum_bench/finger.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as lgw;
import 'package:liquidum_bench/lgw_scenarios.dart';
import 'package:liquidum_bench/scenarios.dart';

void main() {
  for (final Scenario s in <Scenario>[...liquidumScenarios, ...lgwScenarios]) {
    testWidgets('${s.name} runs without errors', (WidgetTester tester) async {
      Finger.enabled = true;
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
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
      for (var i = 0; i < 240; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      // Tear down as the harness does.
      Finger.liftAll();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pumpWidget(const SizedBox());
      for (var i = 0; i < 120; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    });
  }
}
