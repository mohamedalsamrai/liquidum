import 'dart:io';
import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum_bench/main.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as lgw;

void main() {
  testWidgets('the runner goes through every scenario and finishes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final lines = <String>[];
    await runZonedPrints(lines, () async {
      await tester.pumpWidget(
        lgw.LiquidGlassWidgets.wrap(
          theme: const lgw.GlassThemeData.ios26(),
          child: const BenchApp(),
        ),
      );
      for (
        var i = 0;
        i < 12000 && !lines.any((l) => l.startsWith('LIQUIDUM_BENCH_DONE'));
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    });
    File('/tmp/runner_log.txt').writeAsStringSync(lines.join('\n'));
    final results = lines
        .where((l) => l.startsWith('LIQUIDUM_BENCH '))
        .toList();
    // ignore: avoid_print
    print(
      'results: ${results.length}; first: ${results.isEmpty ? '' : results.first.substring(0, 120)}',
    );
    expect(lines.any((l) => l.startsWith('LIQUIDUM_BENCH_DEVICE')), isTrue);
    expect(results.length, order(1).length + order(2).length);
    expect(order(1).length, 20);
    expect(lines.last, startsWith('LIQUIDUM_BENCH_DONE'));
    expect(find.text('Done'), findsOneWidget);
  });
}

Future<void> runZonedPrints(List<String> sink, Future<void> Function() body) {
  return runZoned(
    body,
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) => sink.add(line),
    ),
  );
}
