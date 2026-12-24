import 'dart:async';
import 'dart:convert';
import 'dart:ui' show FrameTiming, FramePhase;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as lgw;

import 'finger.dart';
import 'lgw_scenarios.dart';
import 'scenarios.dart';
import 'stats.dart';

/// Seconds each scenario runs before measuring, so images decode and
/// shaders compile first.
const int warmupMs = int.fromEnvironment('WARMUP_MS', defaultValue: 2000);

/// Seconds measured per scenario.
const int windowMs = int.fromEnvironment('WINDOW_MS', defaultValue: 10000);

/// How many times the whole suite runs.
const int passes = int.fromEnvironment('PASSES', defaultValue: 2);

/// Runs only the scenarios whose names contain this, when set.
const String only = String.fromEnvironment('ONLY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // liquid_glass_widgets' setup, as its README says. Wrapping only adds its
  // theme, which Liquidum's widgets don't read.
  await lgw.LiquidGlassWidgets.initialize();
  runApp(
    lgw.LiquidGlassWidgets.wrap(
      theme: const lgw.GlassThemeData.ios26(),
      child: const BenchApp(),
    ),
  );
}

/// The order of one pass: the scene without glass first, then each scene by
/// both libraries one after the other, Liquidum first on odd passes and
/// liquid_glass_widgets first on even ones, so neither always runs on a
/// warmer phone.
List<Scenario> order(int pass) {
  final List<Scenario> all = <Scenario>[...liquidumScenarios, ...lgwScenarios];
  final List<String> pairs = <String>[];
  for (final Scenario s in all) {
    if (!pairs.contains(s.pair)) pairs.add(s.pair);
  }
  final List<Scenario> out = <Scenario>[];
  for (final String pair in pairs) {
    final List<Scenario> group = <Scenario>[
      for (final Scenario s in all)
        if (s.pair == pair) s,
    ];
    // 'liquidum' sorts after 'liquid_glass_widgets'.
    if (pass.isOdd) {
      group.sort((Scenario a, Scenario b) => b.library.compareTo(a.library));
    } else {
      group.sort((Scenario a, Scenario b) => a.library.compareTo(b.library));
    }
    out.addAll(group);
  }
  return <Scenario>[
    for (final Scenario s in out)
      if (only.isEmpty || s.name.contains(only)) s,
  ];
}

void _emit(String tag, Object data) {
  // print, not debugPrint: profile builds send it to logcat untouched.
  // ignore: avoid_print
  print('$tag ${jsonEncode(data)}');
}

class BenchApp extends StatelessWidget {
  const BenchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const CupertinoApp(
      debugShowCheckedModeBanner: false,
      theme: CupertinoThemeData(brightness: Brightness.light),
      home: BenchRunner(),
    );
  }
}

class BenchRunner extends StatefulWidget {
  const BenchRunner({super.key});

  @override
  State<BenchRunner> createState() => _BenchRunnerState();
}

class _BenchRunnerState extends State<BenchRunner> {
  Scenario? _current;
  Key _key = UniqueKey();
  String _status = 'Starting';
  final List<FrameTiming> _frames = <FrameTiming>[];
  bool _collecting = false;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  void _onTimings(List<FrameTiming> timings) {
    if (_collecting) _frames.addAll(timings);
  }

  /// The engine's timestamp of a fresh frame, in the clock FrameTiming uses.
  Future<int> _frameStamp() async {
    SchedulerBinding.instance.scheduleFrame();
    await SchedulerBinding.instance.endOfFrame;
    return SchedulerBinding.instance.currentSystemFrameTimeStamp.inMicroseconds;
  }

  Future<void> _run() async {
    await Future<void>.delayed(const Duration(seconds: 2));
    final view = View.of(context);
    _emit('LIQUIDUM_BENCH_DEVICE', <String, Object>{
      'refresh_hz': view.display.refreshRate,
      'physical':
          '${view.physicalSize.width.round()}x${view.physicalSize.height.round()}',
      'dpr': view.devicePixelRatio,
      'mode': kProfileMode ? 'profile' : (kReleaseMode ? 'release' : 'debug'),
      'warmup_ms': warmupMs,
      'window_ms': windowMs,
      'passes': passes,
    });
    for (var pass = 1; pass <= passes; pass++) {
      for (final Scenario s in order(pass)) {
        Finger.enabled = true;
        setState(() {
          _current = s;
          _key = UniqueKey();
          _status = '${s.name} (pass $pass)';
        });
        if (pass == 1) {
          // The test spec takes a screenshot on this line, during warm-up,
          // to check the scene draws as it should.
          await Future<void>.delayed(const Duration(milliseconds: 800));
          _emit('LIQUIDUM_BENCH_SHOT', <String, Object>{'scenario': s.name});
          await Future<void>.delayed(
            const Duration(milliseconds: warmupMs - 800),
          );
        } else {
          await Future<void>.delayed(const Duration(milliseconds: warmupMs));
        }
        _frames.clear();
        _collecting = true;
        final int start = await _frameStamp();
        await Future<void>.delayed(const Duration(milliseconds: windowMs));
        final int end = await _frameStamp();
        // Timings arrive in batches; wait for the last one.
        await Future<void>.delayed(const Duration(milliseconds: 1500));
        _collecting = false;
        final List<FrameTiming> inWindow = <FrameTiming>[
          for (final FrameTiming f in _frames)
            if (f.timestampInMicroseconds(FramePhase.vsyncStart) >= start &&
                f.timestampInMicroseconds(FramePhase.vsyncStart) <= end)
              f,
        ];
        final double hz = View.of(context).display.refreshRate;
        final Map<String, Object> json = FrameStats(
          s.name,
          inWindow,
          hz,
          (end - start) / 1000,
        ).toJson();
        json['pass'] = pass;
        json['library'] = s.library;
        json['pair'] = s.pair;
        json['received'] = _frames.length;
        if (s.idle) json['idle'] = true;
        _emit('LIQUIDUM_BENCH', json);
        // Lift any synthetic finger before the widgets under it go away.
        Finger.liftAll();
        await SchedulerBinding.instance.endOfFrame;
        if (!mounted) return;
        Navigator.of(
          context,
          rootNavigator: true,
        ).popUntil((Route<dynamic> r) => r.isFirst);
        setState(() {
          _current = null;
          _key = UniqueKey();
        });
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    }
    setState(() => _status = 'Done');
    _emit('LIQUIDUM_BENCH_DONE', <String, Object>{'ok': true});
  }

  @override
  Widget build(BuildContext context) {
    final Scenario? s = _current;
    return CupertinoPageScaffold(
      child: s == null
          ? Center(child: Text(_status))
          : KeyedSubtree(key: _key, child: s.builder()),
    );
  }
}
