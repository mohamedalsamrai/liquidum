import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/scheduler.dart';
import 'package:liquidum/liquidum.dart';

import 'content.dart';
import 'finger.dart';

typedef ScenarioBuilder = Widget Function();

class Scenario {
  const Scenario(
    this.name,
    this.description,
    this.builder, {
    this.idle = false,
    this.library = 'liquidum',
    String? pair,
  }) : pair = pair ?? name;

  final String name;
  final String description;
  final ScenarioBuilder builder;

  /// `liquidum`, `liquid_glass_widgets`, or `none` for the scene without
  /// glass.
  final String library;

  /// The scene this scenario measures. A Liquidum scenario and a
  /// liquid_glass_widgets one with the same pair draw the same scene, and
  /// run one after the other.
  final String pair;

  /// Nothing moves: the result is how many frames get drawn anyway.
  final bool idle;
}

final List<Scenario> liquidumScenarios = <Scenario>[
  Scenario(
    'baseline_scroll',
    'The same scrolling feed with no glass: the cost of the content alone.',
    () => const Feed(),
    library: 'none',
  ),
  Scenario(
    'tab_scaffold_scroll',
    'GlassTabScaffold with 4 tabs over the scrolling feed.',
    () => const _Tabs(scroll: true),
  ),
  Scenario(
    'nav_page_scroll',
    'GlassPage: large title, bar buttons and a toolbar over the scrolling feed.',
    () => GlassPage(
      title: 'Library',
      largeTitle: true,
      leading: const <GlassBarItem>[
        GlassBarItem(icon: CupertinoIcons.chevron_back),
      ],
      actions: <GlassBarItem>[
        GlassBarItem(icon: CupertinoIcons.share, onPressed: () {}),
        GlassBarItem(icon: CupertinoIcons.ellipsis, onPressed: () {}),
      ],
      toolbar: <GlassBarItem>[
        GlassBarItem(icon: CupertinoIcons.trash, onPressed: () {}),
        const GlassBarItem.space(),
        GlassBarItem(icon: CupertinoIcons.folder, onPressed: () {}),
        const GlassBarItem.space(),
        GlassBarItem(icon: CupertinoIcons.square_pencil, onPressed: () {}),
      ],
      child: const Feed(),
    ),
  ),
  Scenario(
    'floating_glass_x12',
    '12 separate Glass shapes (regular and clear, 44 to 140pt) over the scrolling feed.',
    () => const _Floating(),
  ),
  Scenario(
    'glass_group_morph',
    'A GlassGroup of 5 circles moving together and apart (melting) over the scrolling feed.',
    () => const _GroupMorph(),
  ),
  Scenario(
    'controls_drag',
    'GlassSlider dragged by a finger, GlassSwitch and GlassSegmentedControl changing, over a photo.',
    () => const _Controls(),
  ),
  Scenario(
    'tab_bar_lens_drag',
    'A finger pressing and dragging the tab bar lens end to end and lifting (selects that tab), feed scrolling behind.',
    () => const _Tabs(scroll: true, drag: true),
  ),
  Scenario(
    'tab_switching',
    'Selecting a new tab every 400 ms (selection animation), still content.',
    () => const _Tabs(scroll: false, switching: true),
  ),
  Scenario(
    'sheet_cycle',
    'showGlassSheet opening and closing over the feed, again and again.',
    () => const _SheetCycle(),
  ),
  Scenario(
    'idle_static',
    'Glass shapes and a tab bar over still content, nothing moving.',
    () => const _Idle(),
    idle: true,
  ),
];

/// A widget that calls [onTick] every frame while it is mounted.
abstract class _DrivenState<T extends StatefulWidget> extends State<T>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(onTick);

  void onTick(Duration elapsed);

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

class _Tabs extends StatefulWidget {
  const _Tabs({this.scroll = true, this.drag = false, this.switching = false});

  final bool scroll;
  final bool drag;
  final bool switching;

  @override
  State<_Tabs> createState() => _TabsState();
}

class _TabsState extends _DrivenState<_Tabs> {
  final GlassTabController _controller = GlassTabController();
  final Finger _finger = Finger();
  int _lastSwitch = -1;

  @override
  void onTick(Duration elapsed) {
    final double t = elapsed.inMicroseconds / 1e6;
    if (widget.switching) {
      final int step = (t / 0.4).floor();
      if (step != _lastSwitch) {
        _lastSwitch = step;
        _controller.index = step % 4;
      }
    }
    if (widget.drag) {
      final Rect? bar = rectOf((Widget w) => w is GlassTabBar);
      if (bar == null) return;
      // Press, drag to the other end over 1.2 s, lift there for 0.3 s
      // (which selects that tab), then the same back the other way.
      const double cycle = 1.5;
      final int n = (t / cycle).floor();
      final double c = t - n * cycle;
      final double left = bar.left + bar.width * 0.14;
      final double right = bar.right - bar.width * 0.14;
      final double y = bar.center.dy;
      if (c < 1.2) {
        final double k = 0.5 - 0.5 * math.cos(math.pi * c / 1.2);
        final double from = n.isEven ? left : right;
        final double to = n.isEven ? right : left;
        final Offset at = Offset(from + (to - from) * k, y);
        if (!_finger.isDown) {
          _finger.down(at);
        } else {
          _finger.moveTo(at);
        }
      } else if (_finger.isDown) {
        _finger.up();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget page(int i) => Feed(scroll: widget.scroll, speed: 1600 + 100.0 * i);
    return GlassTabScaffold(
      controller: _controller,
      tabs: <GlassTab>[
        GlassTab(icon: CupertinoIcons.house_fill, label: 'Home', page: page(0)),
        GlassTab(
          icon: CupertinoIcons.square_grid_2x2_fill,
          label: 'New',
          page: page(1),
        ),
        GlassTab(
          icon: CupertinoIcons.dot_radiowaves_left_right,
          label: 'Radio',
          badge: '3',
          page: page(2),
        ),
        GlassTab(
          icon: CupertinoIcons.music_albums_fill,
          label: 'Library',
          page: page(3),
        ),
      ],
    );
  }
}

class _Floating extends StatelessWidget {
  const _Floating();

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.sizeOf(context);
    final List<Widget> glass = <Widget>[];
    const List<double> sides = <double>[44, 56, 72, 96, 120, 140];
    for (var i = 0; i < 12; i++) {
      final double side = sides[i % sides.length];
      final int col = i % 3;
      final int row = i ~/ 3;
      glass.add(
        Positioned(
          left: 16 + col * (size.width - 32 - 140) / 2,
          top: 90 + row * (size.height - 240) / 4,
          width: i.isEven ? side : side * 1.6,
          height: side,
          child: Glass(
            style: i % 3 == 0 ? GlassStyle.clear : GlassStyle.regular,
            radius: i % 4 == 0 ? 16 : null,
            child: const Center(
              child: Icon(
                CupertinoIcons.heart_fill,
                color: CupertinoColors.white,
              ),
            ),
          ),
        ),
      );
    }
    return Stack(
      children: <Widget>[
        const Positioned.fill(child: GlassBackdrop(child: Feed())),
        ...glass,
      ],
    );
  }
}

class _GroupMorph extends StatefulWidget {
  const _GroupMorph();

  @override
  State<_GroupMorph> createState() => _GroupMorphState();
}

class _GroupMorphState extends _DrivenState<_GroupMorph> {
  double _t = 0;

  @override
  void onTick(Duration elapsed) {
    setState(() => _t = elapsed.inMicroseconds / 1e6);
  }

  @override
  Widget build(BuildContext context) {
    // 0 = together, 1 = apart, 2 s a cycle.
    final double spread = 0.5 - 0.5 * math.cos(_t * math.pi);
    const double side = 64;
    return Stack(
      children: <Widget>[
        const Positioned.fill(child: GlassBackdrop(child: Feed())),
        Center(
          child: SizedBox(
            width: 360,
            height: 160,
            child: GlassGroup(
              spacing: 20,
              child: Stack(
                children: <Widget>[
                  for (var i = 0; i < 5; i++)
                    Positioned(
                      left:
                          180 -
                          side / 2 +
                          (i - 2) * (side * 0.55 + 22 * spread),
                      top: 80 - side / 2 + math.sin(_t * 2 + i) * 18 * spread,
                      width: side,
                      height: side,
                      child: const Glass(
                        child: Icon(
                          CupertinoIcons.star_fill,
                          color: CupertinoColors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Controls extends StatefulWidget {
  const _Controls();

  @override
  State<_Controls> createState() => _ControlsState();
}

class _ControlsState extends _DrivenState<_Controls> {
  final GlobalKey _sliderKey = GlobalKey();
  final Finger _finger = Finger();
  double _value = 0;
  bool _on = false;
  int _segment = 0;
  int _lastSwitch = -1;
  int _lastSegment = -1;

  @override
  void onTick(Duration elapsed) {
    final double t = elapsed.inMicroseconds / 1e6;
    final int s = (t / 0.6).floor();
    if (s != _lastSwitch) {
      _lastSwitch = s;
      setState(() => _on = s.isOdd);
    }
    final int g = (t / 0.8).floor();
    if (g != _lastSegment) {
      _lastSegment = g;
      setState(() => _segment = g % 3);
    }
    final RenderBox? box =
        _sliderKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final Rect r = box.localToGlobal(Offset.zero) & box.size;
    // Hold the thumb and sweep it: 1.6 s a sweep, lift for 0.3 s each 2 s.
    const double inset = 16;
    final double c = t % 2.0;
    if (c < 1.7) {
      final double k = 0.5 - 0.5 * math.cos(math.pi * 2 * c / 1.7);
      final double x = r.left + inset + (r.width - 2 * inset) * k;
      final Offset at = Offset(x, r.center.dy);
      if (!_finger.isDown) {
        _finger.down(
          Offset(r.left + inset + (r.width - 2 * inset) * _value, r.center.dy),
        );
      }
      _finger.moveTo(at);
    } else if (_finger.isDown) {
      _finger.up();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        const Positioned.fill(
          child: GlassBackdrop(child: Stack(children: <Widget>[Still()])),
        ),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(
                key: _sliderKey,
                width: 300,
                child: GlassSlider(
                  value: _value,
                  onChanged: (double v) => setState(() => _value = v),
                ),
              ),
              const SizedBox(height: 40),
              GlassSwitch(
                value: _on,
                onChanged: (bool v) => setState(() => _on = v),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: 300,
                child: GlassSegmentedControl<int>(
                  groupValue: _segment,
                  onValueChanged: (int v) => setState(() => _segment = v),
                  children: const <int, Widget>{
                    0: Text('Day'),
                    1: Text('Week'),
                    2: Text('Month'),
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SheetCycle extends StatefulWidget {
  const _SheetCycle();

  @override
  State<_SheetCycle> createState() => _SheetCycleState();
}

class _SheetCycleState extends State<_SheetCycle> {
  bool _alive = true;

  @override
  void initState() {
    super.initState();
    _loop();
  }

  Future<void> _loop() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    while (_alive && mounted) {
      final NavigatorState nav = Navigator.of(context, rootNavigator: true);
      showGlassSheet<void>(
        context: context,
        detents: const <GlassSheetDetent>[GlassSheetDetent.medium],
        builder: (BuildContext context) => ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            for (var i = 0; i < 12; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Sheet row $i',
                  style: const TextStyle(
                    fontSize: 17,
                    color: CupertinoColors.black,
                  ),
                ),
              ),
          ],
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      if (!_alive) break;
      nav.pop();
      await Future<void>.delayed(const Duration(milliseconds: 700));
    }
  }

  @override
  void dispose() {
    _alive = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const GlassBackdrop(child: Feed(scroll: false));
  }
}

class _Idle extends StatelessWidget {
  const _Idle();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        const Positioned.fill(child: GlassBackdrop(child: Feed(scroll: false))),
        for (var i = 0; i < 4; i++)
          Positioned(
            left: 24 + i * 80.0,
            top: 160,
            width: 64,
            height: 64,
            child: const Glass(),
          ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 24,
          child: SafeArea(
            child: GlassTabBar(
              items: const <GlassTabItem>[
                GlassTabItem(
                  icon: Icon(CupertinoIcons.house_fill),
                  label: 'Home',
                ),
                GlassTabItem(
                  icon: Icon(CupertinoIcons.search),
                  label: 'Search',
                ),
                GlassTabItem(
                  icon: Icon(CupertinoIcons.person_fill),
                  label: 'Me',
                ),
              ],
              selectedIndex: 0,
              onSelected: (_) {},
            ),
          ),
        ),
      ],
    );
  }
}
