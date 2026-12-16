// The same scenes as scenarios.dart, drawn with liquid_glass_widgets
// (https://pub.dev/packages/liquid_glass_widgets) set up as its README says:
// `LiquidGlassWidgets.initialize()` in main, the app wrapped in
// `LiquidGlassWidgets.wrap()` with its iOS 26 theme, and each widget at its
// default quality unless a scenario says otherwise. Where Liquidum's scene
// shares one backdrop read (`GlassBackdrop`), this side uses the package's
// own equivalent (`GlassBackdropGroup`, or the sharing `GlassScaffold` and
// its bars do by themselves).
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as lgw;

import 'content.dart';
import 'finger.dart';
import 'scenarios.dart';

const String _lib = 'liquid_glass_widgets';

final List<Scenario> lgwScenarios = <Scenario>[
  Scenario(
    'lgw_tab_scaffold_scroll',
    'GlassScaffold with a GlassTabBar.bottom of 4 tabs over the scrolling feed.',
    () => const _Tabs(scroll: true),
    library: _lib,
    pair: 'tab_scaffold_scroll',
  ),
  Scenario(
    'lgw_nav_page_scroll',
    'GlassScaffold with GlassAppBar.pinned (back, share, more), a '
        'GlassLargeTitle and a GlassToolbar of 3 buttons over the scrolling '
        'feed.',
    () => const _NavPage(),
    library: _lib,
    pair: 'nav_page_scroll',
  ),
  Scenario(
    'lgw_floating_glass_x12',
    '12 separate GlassContainers at their default quality (standard), in a '
        'GlassBackdropGroup over the scrolling feed.',
    () => const _Floating(premium: false),
    library: _lib,
    pair: 'floating_glass_x12',
  ),
  Scenario(
    'lgw_floating_glass_x12_premium',
    'The same 12 GlassContainers at GlassQuality.premium, each in its own '
        'layer, in a GlassBackdropGroup.',
    () => const _Floating(premium: true),
    library: _lib,
    pair: 'floating_glass_x12_premium',
  ),
  Scenario(
    'lgw_glass_group_morph',
    '5 GlassContainers in an AdaptiveLiquidGlassLayer (premium, blend 20) '
        'moving together and apart over the scrolling feed.',
    () => const _GroupMorph(),
    library: _lib,
    pair: 'glass_group_morph',
  ),
  Scenario(
    'lgw_controls_drag',
    'GlassSlider dragged by a finger, GlassSwitch and GlassSegmentedControl '
        'changing, over a photo.',
    () => const _Controls(),
    library: _lib,
    pair: 'controls_drag',
  ),
  Scenario(
    'lgw_tab_bar_lens_drag',
    'A finger pressing and dragging across GlassTabBar.bottom end to end and '
        'lifting, feed scrolling behind.',
    () => const _Tabs(scroll: true, drag: true),
    library: _lib,
    pair: 'tab_bar_lens_drag',
  ),
  Scenario(
    'lgw_tab_switching',
    'Selecting a new tab every 400 ms, still content.',
    () => const _Tabs(scroll: false, switching: true),
    library: _lib,
    pair: 'tab_switching',
  ),
  Scenario(
    'lgw_sheet_cycle',
    'GlassModalSheet.show (half height) opening and closing over the feed, '
        'again and again.',
    () => const _SheetCycle(),
    library: _lib,
    pair: 'sheet_cycle',
  ),
  Scenario(
    'lgw_idle_static',
    'Glass shapes and a tab bar over still content, nothing moving.',
    () => const _Idle(),
    idle: true,
    library: _lib,
    pair: 'idle_static',
  ),
];

/// A widget that calls [onTick] every frame while it is mounted.
abstract class _DrivenState<T extends StatefulWidget> extends State<T>
    with SingleTickerProviderStateMixin {
  late final ticker = createTicker(onTick);

  void onTick(Duration elapsed);

  @override
  void initState() {
    super.initState();
    ticker.start();
  }

  @override
  void dispose() {
    ticker.dispose();
    super.dispose();
  }
}

const List<lgw.GlassTab> _tabs = <lgw.GlassTab>[
  lgw.GlassTab(icon: Icon(CupertinoIcons.house_fill), label: 'Home'),
  lgw.GlassTab(icon: Icon(CupertinoIcons.square_grid_2x2_fill), label: 'New'),
  lgw.GlassTab(
    icon: Icon(CupertinoIcons.dot_radiowaves_left_right),
    label: 'Radio',
  ),
  lgw.GlassTab(icon: Icon(CupertinoIcons.music_albums_fill), label: 'Library'),
];

class _Tabs extends StatefulWidget {
  const _Tabs({this.scroll = true, this.drag = false, this.switching = false});

  final bool scroll;
  final bool drag;
  final bool switching;

  @override
  State<_Tabs> createState() => _TabsState();
}

class _TabsState extends _DrivenState<_Tabs> {
  final Finger _finger = Finger();
  int _index = 0;
  int _lastSwitch = -1;

  @override
  void onTick(Duration elapsed) {
    final double t = elapsed.inMicroseconds / 1e6;
    if (widget.switching) {
      final int step = (t / 0.4).floor();
      if (step != _lastSwitch) {
        _lastSwitch = step;
        setState(() => _index = step % 4);
      }
    }
    if (widget.drag) {
      final Rect? bar = rectOf((Widget w) => w is lgw.GlassTabBar);
      if (bar == null) return;
      // As Liquidum's: press, drag to the other end over 1.2 s, lift there
      // for 0.3 s, then the same back the other way.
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
  Widget build(BuildContext context) {
    return lgw.GlassScaffold(
      body: Feed(
        key: ValueKey<int>(_index),
        scroll: widget.scroll,
        speed: 1600 + 100.0 * _index,
      ),
      bottomBar: lgw.GlassTabBar.bottom(
        tabs: _tabs,
        selectedIndex: _index,
        onTabSelected: (int i) => setState(() => _index = i),
      ),
    );
  }
}

class _NavPage extends StatefulWidget {
  const _NavPage();

  @override
  State<_NavPage> createState() => _NavPageState();
}

class _NavPageState extends State<_NavPage> {
  final lgw.GlassLargeTitleController _large = lgw.GlassLargeTitleController();

  static void _none() {}

  @override
  void dispose() {
    _large.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double top = MediaQuery.paddingOf(context).top + 44;
    return lgw.GlassScaffold(
      appBar: lgw.GlassAppBar.pinned(
        title: const Text('Library'),
        backButton: false,
        leading: const <lgw.GlassBarItem>[
          lgw.GlassBarItem.icon(
            icon: Icon(CupertinoIcons.chevron_back),
            onTap: _none,
          ),
        ],
        actions: const <lgw.GlassBarItem>[
          lgw.GlassBarItem.icon(icon: Icon(CupertinoIcons.share), onTap: _none),
          lgw.GlassBarItem.icon(
            icon: Icon(CupertinoIcons.ellipsis),
            onTap: _none,
          ),
        ],
        largeTitleController: _large,
      ),
      bottomBar: const lgw.GlassToolbar(
        children: <Widget>[
          lgw.GlassIconButton(
            icon: Icon(CupertinoIcons.trash),
            onPressed: _none,
          ),
          Spacer(),
          lgw.GlassIconButton(
            icon: Icon(CupertinoIcons.folder),
            onPressed: _none,
          ),
          Spacer(),
          lgw.GlassIconButton(
            icon: Icon(CupertinoIcons.square_pencil),
            onPressed: _none,
          ),
        ],
      ),
      // Neither GlassScaffold nor GlassLargeTitle pads the scroll view for
      // the bar, so the title starts below a spacer as tall as the bar.
      body: Feed(
        controller: _large.scrollController,
        leading: <Widget>[
          SliverToBoxAdapter(child: SizedBox(height: top)),
          lgw.GlassLargeTitle(text: 'Library', controller: _large),
        ],
      ),
    );
  }
}

class _Floating extends StatelessWidget {
  const _Floating({required this.premium});

  final bool premium;

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.sizeOf(context);
    final lgw.LiquidGlassSettings clear = lgw.LiquidGlassSettings.clear(
      context,
    );
    final List<Widget> glass = <Widget>[];
    const List<double> sides = <double>[44, 56, 72, 96, 120, 140];
    for (var i = 0; i < 12; i++) {
      final double side = sides[i % sides.length];
      final int col = i % 3;
      final int row = i ~/ 3;
      final double width = i.isEven ? side : side * 1.6;
      glass.add(
        Positioned(
          left: 16 + col * (size.width - 32 - 140) / 2,
          top: 90 + row * (size.height - 240) / 4,
          width: width,
          height: side,
          child: lgw.GlassContainer(
            width: width,
            height: side,
            shape: lgw.LiquidRoundedSuperellipse(
              borderRadius: i % 4 == 0 ? 16 : side / 2,
            ),
            // Liquidum's scene makes every third shape clear glass.
            settings: i % 3 == 0 ? clear : null,
            useOwnLayer: premium,
            quality: premium ? lgw.GlassQuality.premium : null,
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
        const Positioned.fill(child: Feed()),
        Positioned.fill(
          child: lgw.GlassBackdropGroup(child: Stack(children: glass)),
        ),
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
    // As Liquidum's: 0 = together, 1 = apart, 2 s a cycle.
    final double spread = 0.5 - 0.5 * math.cos(_t * math.pi);
    const double side = 64;
    return Stack(
      children: <Widget>[
        const Positioned.fill(child: Feed()),
        Center(
          child: SizedBox(
            width: 360,
            height: 160,
            child: lgw.AdaptiveLiquidGlassLayer(
              quality: lgw.GlassQuality.premium,
              blendAmount: 20,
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
                      child: const lgw.GlassContainer(
                        width: side,
                        height: side,
                        shape: lgw.LiquidRoundedSuperellipse(
                          borderRadius: side / 2,
                        ),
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
    // As Liquidum's: hold the thumb and sweep it, 1.6 s a sweep, lift for
    // 0.3 s each 2 s.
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
        const Still(),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(
                key: _sliderKey,
                width: 300,
                child: lgw.GlassSlider(
                  value: _value,
                  onChanged: (double v) => setState(() => _value = v),
                ),
              ),
              const SizedBox(height: 40),
              lgw.GlassSwitch(
                value: _on,
                onChanged: (bool v) => setState(() => _on = v),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: 300,
                child: lgw.GlassSegmentedControl(
                  segments: const <lgw.GlassSegment>[
                    lgw.GlassSegment(label: 'Day'),
                    lgw.GlassSegment(label: 'Week'),
                    lgw.GlassSegment(label: 'Month'),
                  ],
                  selectedIndex: _segment,
                  onSegmentSelected: (int v) => setState(() => _segment = v),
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
      lgw.GlassModalSheet.show<void>(
        context: context,
        useRootNavigator: true,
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
    return const Feed(scroll: false);
  }
}

class _Idle extends StatelessWidget {
  const _Idle();

  static void _none(int _) {}

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        const Positioned.fill(child: Feed(scroll: false)),
        for (var i = 0; i < 4; i++)
          Positioned(
            left: 24 + i * 80.0,
            top: 160,
            width: 64,
            height: 64,
            child: const lgw.GlassContainer(
              width: 64,
              height: 64,
              shape: lgw.LiquidRoundedSuperellipse(borderRadius: 32),
            ),
          ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: lgw.GlassTabBar.bottom(
            tabs: const <lgw.GlassTab>[
              lgw.GlassTab(
                icon: Icon(CupertinoIcons.house_fill),
                label: 'Home',
              ),
              lgw.GlassTab(icon: Icon(CupertinoIcons.search), label: 'Search'),
              lgw.GlassTab(icon: Icon(CupertinoIcons.person_fill), label: 'Me'),
            ],
            selectedIndex: 0,
            onTabSelected: _none,
          ),
        ),
      ],
    );
  }
}
