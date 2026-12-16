import 'dart:math' as math;
import 'dart:ui' show FrameTiming;

/// Summary of one scenario's frames.
class FrameStats {
  FrameStats(
    this.scenario,
    List<FrameTiming> frames,
    this.refreshRate,
    this.windowMs,
  ) : count = frames.length,
      build = Dist(frames.map((f) => _ms(f.buildDuration)).toList()),
      raster = Dist(frames.map((f) => _ms(f.rasterDuration)).toList()),
      total = Dist(frames.map((f) => _ms(f.totalSpan)).toList()) {
    final double budget = 1000 / refreshRate;
    var janky = 0;
    var buildJanky = 0;
    var rasterJanky = 0;
    var missed = 0;
    for (final FrameTiming f in frames) {
      final double b = _ms(f.buildDuration);
      final double r = _ms(f.rasterDuration);
      if (b > budget) buildJanky++;
      if (r > budget) rasterJanky++;
      if (b > budget || r > budget) janky++;
      // Vsyncs the frame overran by, past its own.
      missed += math.max(0, (math.max(b, r) / budget).ceil() - 1);
    }
    jankyFrames = janky;
    buildJankyFrames = buildJanky;
    rasterJankyFrames = rasterJanky;
    missedVsyncs = missed;
  }

  final String scenario;
  final int count;
  final double refreshRate;
  final double windowMs;
  final Dist build;
  final Dist raster;
  final Dist total;
  late final int jankyFrames;
  late final int buildJankyFrames;
  late final int rasterJankyFrames;
  late final int missedVsyncs;

  static double _ms(Duration d) => d.inMicroseconds / 1000;

  Map<String, Object> toJson() => <String, Object>{
    'scenario': scenario,
    'frames': count,
    'window_ms': windowMs.round(),
    'refresh_hz': double.parse(refreshRate.toStringAsFixed(1)),
    'budget_ms': double.parse((1000 / refreshRate).toStringAsFixed(2)),
    'fps': count == 0
        ? 0
        : double.parse((count / (windowMs / 1000)).toStringAsFixed(1)),
    'build': build.toJson(),
    'raster': raster.toJson(),
    'total': total.toJson(),
    'jank_pct': count == 0
        ? 0
        : double.parse((100 * jankyFrames / count).toStringAsFixed(2)),
    'build_jank': buildJankyFrames,
    'raster_jank': rasterJankyFrames,
    'missed_vsyncs': missedVsyncs,
  };
}

class Dist {
  Dist(List<double> values) : _v = values..sort();

  final List<double> _v;

  double _pct(double p) {
    if (_v.isEmpty) return 0;
    final int i = ((p / 100) * (_v.length - 1)).round();
    return _v[i];
  }

  double get mean => _v.isEmpty ? 0 : _v.reduce((a, b) => a + b) / _v.length;

  static double _r(double x) => double.parse(x.toStringAsFixed(2));

  Map<String, double> toJson() => <String, double>{
    'avg': _r(mean),
    'p50': _r(_pct(50)),
    'p90': _r(_pct(90)),
    'p99': _r(_pct(99)),
    'max': _r(_v.isEmpty ? 0 : _v.last),
  };
}
