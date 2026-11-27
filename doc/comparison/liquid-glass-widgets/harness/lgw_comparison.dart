// The third side of the comparison: liquid_glass_widgets
// (https://pub.dev/packages/liquid_glass_widgets) laid out as comparison.dart
// lays out UIKit's and Liquidum's widgets, over the same backgrounds, from
// the same `<tmp>/comparison.txt`:
//
//   lgw <background> [shapes=<set>] [dark] [premium] [theme=ios26|ios27]
//
// Without `shapes=` it shows the tab bar (GlassTabBar.bottom) with the
// comparison's four tabs. The package is set up as its README says
// (`LiquidGlassWidgets.initialize()`, `LiquidGlassWidgets.wrap()`), with its
// iOS 26 theme (`GlassThemeData.ios26()`) unless `theme=ios27` (the
// package's default) is given; widgets keep their default sizes and quality
// unless `premium` asks for GlassQuality.premium on every widget, the tab
// bar too (its lifted lens bends the backdrop only at that quality).
//
//   present kind=alert|actionsheet|sheet|popover [style=dark] [bg=<bg>]
//
// is the research catalog's presentation page, as menus_comparison.dart's
// (44pt blocks, gray "Show" and "Anchor" labels, the anchor 100 x 44 at
// 170,400), with the package's GlassDialog (Title, A message; OK, Delete,
// Cancel, in UIKit's order), showGlassConfirmationDialog without a source
// (OK, Delete; Cancel),
// GlassModalSheet.show (a "Sheet" headline at 24,24) or a GlassPopover on the
// anchor (240 x 160, "Popover" at 20,20), shown 0.5s after the first frame.
//
//   menus [items=<list>]
//
// is the catalog's menus page as menus_comparison.dart's, with only its
// ellipsis button (at 200,200, UIKit's 34.33pt glass circle) as a
// GlassPullDownButton of the items ("Title/symbol[/d]", comma-separated),
// and the two tiles in GlassContextMenus of the same items.
//
//   datepicker [at=x,y] [date=yyyy-MM-dd_HH:mm] [inline=1] [width=<pt>]
//
// is the catalog's date picker page: over the blocks, a
// GlassDatePicker.compact (date mode) whose top left is at x,y (UIKit's
// label's, as menus_comparison.dart's), or with `inline=1` a
// GlassDatePicker.graphical there, `width=` points wide (UIKit's inline
// picker's frame).
//
//   barsroot [title=<t>] [nav=<items>] [tool=<items>] [large=1] [scroll=1]
//            [offset=<pt>] [inset=<pt>] [bg=<background>] [style=dark]
//            [fullblur=1]
//
// is bars_comparison.dart's root page (the catalog's native bars page) with
// the package's bars: a GlassScaffold over the 44pt blocks (or white) whose
// appBar is a GlassAppBar.pinned of GlassBarItems, the package's mirror of
// UIBarButtonItem ("i:<symbol>" an icon, "t:<title>" a text item,
// "p:<title>" a prominent one, "|" a GlassBarItem.spacer that splits the
// group), and whose bottomBar is a GlassToolbar of GlassIconButtons ("~" a
// Spacer). The icons are bars_comparison.dart's CupertinoIcons. Neither
// GlassScaffold nor GlassLargeTitle pads the body's scroll view for the bar,
// so its content starts below a spacer as tall as the status bar and the
// bar's 44pt (or `inset=` points). `large=1` puts a GlassLargeTitle below
// the spacer; `scroll=1` makes the body a 3000pt column of blocks, scrolled
// `offset=` points past where it rests; `fullblur=1` sets the app bar's
// GlassAppBarSurfaceStyle.fullBlur (its scroll-under surface, the iOS 27
// default).
// The tab bar and shapes pages draw comparison.dart's clock code: 12 bits
// at 0,838 giving the milliseconds since the touch began, on the frame
// clock, so recorded frames can be matched to the touch (and with the
// `beat` flag its heartbeat block, flipping every frame from launch).
// Writes `<tmp>/ready.txt` 2s after the first frame.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as lgw;

import 'native_glass.dart';
import 'sf_symbol.dart';
import 'tabs.dart';

const Size _screen = Size(440, 956);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await lgw.LiquidGlassWidgets.initialize();
  await SfSymbol.precache(tabs.map((TabSpec t) => t.symbol));
  final file = File('${Directory.systemTemp.path}/comparison.txt');
  final List<String> config = file.existsSync()
      ? file.readAsStringSync().trim().split(' ')
      : <String>['lgw', 'blocks'];
  final Set<String> flags = config.skip(2).toSet();
  String? option(String name) => flags
      .where((String f) => f.startsWith('$name='))
      .map((String f) => f.substring(name.length + 1))
      .firstOrNull;
  final ready = File('${Directory.systemTemp.path}/ready.txt');
  if (ready.existsSync()) {
    ready.deleteSync();
  }
  WidgetsBinding.instance.addPostFrameCallback((_) {
    Timer(const Duration(seconds: 2), () => ready.writeAsStringSync('ready'));
  });
  if (config.first == 'datepicker') {
    final Map<String, String> o = <String, String>{
      for (final String f in config.skip(1))
        f.split('=').first: f.substring(f.indexOf('=') + 1),
    };
    runApp(
      lgw.LiquidGlassWidgets.wrap(
        theme: const lgw.GlassThemeData.ios26(),
        child: _DatePicker(options: o),
      ),
    );
    return;
  }
  if (config.first == 'barsroot') {
    final Map<String, String> o = <String, String>{
      for (final String f in config.skip(1))
        f.split('=').first: f.substring(f.indexOf('=') + 1),
    };
    runApp(
      lgw.LiquidGlassWidgets.wrap(
        theme: const lgw.GlassThemeData.ios26(),
        child: _Bars(options: o),
      ),
    );
    return;
  }
  if (config.first == 'menus') {
    final Map<String, String> o = <String, String>{
      for (final String f in config.skip(1))
        f.split('=').first: f.substring(f.indexOf('=') + 1),
    };
    runApp(
      lgw.LiquidGlassWidgets.wrap(
        theme: const lgw.GlassThemeData.ios26(),
        child: _Menus(items: o['items'] ?? 'One,Two'),
      ),
    );
    return;
  }
  if (config.first == 'present') {
    final Map<String, String> o = <String, String>{
      for (final String f in config.skip(1))
        f.split('=').first: f.substring(f.indexOf('=') + 1),
    };
    runApp(
      lgw.LiquidGlassWidgets.wrap(
        theme: o['theme'] == 'ios27'
            ? const lgw.GlassThemeData.ios27()
            : const lgw.GlassThemeData.ios26(),
        child: _Present(options: o),
      ),
    );
    return;
  }
  final bool dark = flags.contains('dark');
  runApp(
    lgw.LiquidGlassWidgets.wrap(
      theme: option('theme') == 'ios27'
          ? const lgw.GlassThemeData.ios27()
          : const lgw.GlassThemeData.ios26(),
      child: _TouchClock(
        heartbeat: flags.contains('beat'),
        child: _App(
          background: config.length > 1 ? config[1] : 'blocks',
          shapes: glassSets[option('shapes')],
          dark: dark,
          quality: flags.contains('premium') ? lgw.GlassQuality.premium : null,
        ),
      ),
    ),
  );
}

/// comparison.dart's clock code over [child]: the milliseconds since the
/// touch began, on the frame clock (the first frame after a touch counts as
/// half a frame in), as 12 black bits at 0,838.
class _TouchClock extends StatefulWidget {
  const _TouchClock({required this.heartbeat, required this.child});

  /// The `beat` flag: comparison.dart's heartbeat block, flipping every
  /// frame from launch.
  final bool heartbeat;
  final Widget child;

  @override
  State<_TouchClock> createState() => _TouchClockState();
}

class _TouchClockState extends State<_TouchClock>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<int> _ms = ValueNotifier<int>(0);
  final ValueNotifier<int> _beat = ValueNotifier<int>(0);
  late final Ticker _ticker = createTicker(_onTick);
  Duration? _touchFrame;
  bool _pending = false;
  bool _down = false;

  @override
  void initState() {
    super.initState();
    GestureBinding.instance.pointerRouter.addGlobalRoute(_track);
    if (widget.heartbeat) {
      _ticker.start();
    }
  }

  void _track(PointerEvent event) {
    if (event is PointerDownEvent) {
      _pending = true;
      _down = true;
      if (!_ticker.isActive) {
        _ticker.start();
      }
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      _down = false;
    }
  }

  void _onTick(Duration _) {
    _beat.value++;
    final Duration now = SchedulerBinding.instance.currentFrameTimeStamp;
    if (_pending) {
      _pending = false;
      _touchFrame = now - const Duration(microseconds: 8333);
    }
    final Duration? touch = _touchFrame;
    if (touch == null) {
      return;
    }
    final Duration since = now - touch;
    _ms.value = since.inMilliseconds.clamp(0, 4095);
    if (!widget.heartbeat && !_down && since > const Duration(seconds: 4)) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_track);
    _ticker.dispose();
    _ms.dispose();
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Stack(
      children: <Widget>[
        widget.child,
        Positioned(
          left: 0,
          top: 838,
          width: 4 + 13 * 8,
          height: 8,
          child: IgnorePointer(child: CustomPaint(painter: _Clock(_ms, _beat))),
        ),
      ],
    ),
  );
}

class _Clock extends CustomPainter {
  _Clock(this.value, this.beat)
    : super(repaint: Listenable.merge(<Listenable>[value, beat]));

  final ValueNotifier<int> value;
  final ValueNotifier<int> beat;

  @override
  void paint(Canvas canvas, Size size) {
    for (var bit = 0; bit < 13; bit++) {
      final bool on = bit == 12
          ? beat.value.isOdd
          : value.value >> (11 - bit) & 1 == 1;
      if (on) {
        canvas.drawRect(
          Rect.fromLTWH(4.0 + bit * 8, 0, 6, 8),
          Paint()..color = const Color(0xFF000000),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Clock oldDelegate) => false;
}

class _App extends StatefulWidget {
  const _App({
    required this.background,
    required this.shapes,
    required this.dark,
    required this.quality,
  });

  final String background;
  final List<GlassSpec>? shapes;
  final bool dark;
  final lgw.GlassQuality? quality;

  @override
  State<_App> createState() => _AppState();
}

class _AppState extends State<_App> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final Brightness brightness = widget.dark
        ? Brightness.dark
        : Brightness.light;
    return MediaQuery(
      data: MediaQueryData.fromView(
        View.of(context),
      ).copyWith(platformBrightness: brightness),
      child: CupertinoApp(
        debugShowCheckedModeBanner: false,
        theme: CupertinoThemeData(brightness: brightness),
        home: Builder(
          builder: (BuildContext context) {
            final Size size = MediaQuery.sizeOf(context);
            final origin = Offset(
              (size.width - _screen.width) / 2,
              size.height - _screen.height,
            );
            // With the bar, comparison.dart's white marker band (24pt,
            // 123pt up from the bottom) is part of the background.
            final Widget background = CustomPaint(
              painter: _Background(
                widget.background,
                origin,
                band: widget.shapes == null,
              ),
            );
            return lgw.GlassScaffold(
              background: background,
              // No scroll view here: UIKit's side has no scroll edge effect.
              edgeFade: false,
              bottomBar: widget.shapes == null
                  ? lgw.GlassTabBar.bottom(
                      tabs: <lgw.GlassTab>[
                        for (final TabSpec t in tabs)
                          lgw.GlassTab(
                            // UIKit's symbol, in the box of the package's
                            // default 24pt icon (symbols vary in size).
                            icon: SizedBox.square(
                              dimension: 24,
                              child: OverflowBox(
                                maxWidth: 48,
                                maxHeight: 48,
                                child: SfSymbol(t.symbol, fallback: t.icon),
                              ),
                            ),
                            label: t.label,
                          ),
                      ],
                      selectedIndex: _selected,
                      onTabSelected: (int i) => setState(() => _selected = i),
                      quality: widget.quality,
                    )
                  : null,
              body: widget.shapes == null
                  ? const SizedBox.expand()
                  : Stack(
                      children: <Widget>[
                        Positioned(
                          left: origin.dx,
                          top: origin.dy,
                          width: _screen.width,
                          height: _screen.height,
                          child: Stack(
                            children: <Widget>[
                              for (final GlassSpec s in widget.shapes!)
                                _place(s),
                            ],
                          ),
                        ),
                      ],
                    ),
            );
          },
        ),
      ),
    );
  }

  Widget _place(GlassSpec s) {
    final lgw.GlassQuality? q = widget.quality;
    if (s.control != null) {
      // Centered in UIKit's frame, at the package's own size.
      return Positioned.fromRect(
        rect: s.rect,
        child: OverflowBox(
          maxWidth: s.control == 'switch' ? double.infinity : s.rect.width,
          maxHeight: double.infinity,
          child: Center(
            child: _Control(spec: s, quality: q),
          ),
        ),
      );
    }
    if (s.button != null) {
      return Positioned(
        left: s.rect.left,
        top: s.rect.top,
        child: _button(s, q),
      );
    }
    final double r = s.radius ?? s.rect.shortestSide / 2;
    return Positioned.fromRect(
      rect: s.rect,
      child: lgw.GlassContainer(
        width: s.rect.width,
        height: s.rect.height,
        shape: lgw.LiquidRoundedSuperellipse(borderRadius: r),
        color: s.tint,
        quality: q,
      ),
    );
  }

  // UIKit's sizes in English (measured on the simulator): the package has
  // no sized text button, so its buttons take UIKit's height and padding.
  static const Map<String, (double, double, double, double)> _sizes =
      <String, (double, double, double, double)>{
        // height, icon-only circle, side padding, font size
        'mini': (28, 28, 10, 15),
        'small': (28, 28, 10, 15),
        'medium': (34.33, 34.33, 12, 17),
        'large': (50.33, 50.33, 20, 17),
      };

  Widget _button(GlassSpec s, lgw.GlassQuality? q) {
    final (double height, double circle, double side, double font) =
        _sizes[s.size]!;
    final lgw.GlassButtonStyle style = s.prominent
        ? lgw.GlassButtonStyle.prominent
        : lgw.GlassButtonStyle.filled;
    void onTap() {}
    if (s.button!.isEmpty) {
      return lgw.GlassIconButton(
        icon: const Icon(CupertinoIcons.add),
        onPressed: s.enabled ? onTap : null,
        size: circle,
        style: style,
        tintColor: s.tint,
        quality: q,
      );
    }
    return lgw.GlassButton.custom(
      onTap: onTap,
      enabled: s.enabled,
      height: height,
      shape: lgw.LiquidRoundedSuperellipse(borderRadius: height / 2),
      style: style,
      tintColor: s.tint,
      quality: q,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (s.icon) ...<Widget>[
              Icon(CupertinoIcons.add, size: font + 3),
              const SizedBox(width: 4),
            ],
            Text(
              s.button!,
              style: TextStyle(fontSize: font, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

class _Control extends StatefulWidget {
  const _Control({required this.spec, required this.quality});

  final GlassSpec spec;
  final lgw.GlassQuality? quality;

  @override
  State<_Control> createState() => _ControlState();
}

class _ControlState extends State<_Control> {
  late bool _on = widget.spec.on;
  late double _value = widget.spec.value;
  late int _selected = widget.spec.selected;

  @override
  Widget build(BuildContext context) {
    final GlassSpec s = widget.spec;
    final lgw.GlassQuality? q = widget.quality;
    switch (s.control) {
      case 'switch':
        return lgw.GlassSwitch(
          value: _on,
          onChanged: s.enabled ? (bool v) => setState(() => _on = v) : null,
          activeColor: s.tint,
          thumbColor: s.thumbColor ?? CupertinoColors.white,
          quality: q,
        );
      case 'slider':
        return lgw.GlassSlider(
          value: _value,
          onChanged: s.enabled
              ? (double v) => setState(() => _value = v)
              : null,
          activeColor: s.tint,
          thumbColor: s.thumbColor ?? CupertinoColors.white,
          quality: q,
        );
      default:
        return lgw.GlassSegmentedControl(
          segments: <lgw.GlassSegment>[
            for (final String item in s.items) lgw.GlassSegment(label: item),
          ],
          selectedIndex: _selected,
          onSegmentSelected: s.enabled
              ? (int i) => setState(() => _selected = i)
              : (int _) {},
          indicatorColor: s.tint,
          quality: q,
        );
    }
  }
}

/// comparison.dart's backgrounds (the ones this comparison uses).
class _Background extends CustomPainter {
  const _Background(this.kind, this.origin, {this.band = false});

  final String kind;
  final Offset origin;
  final bool band;

  static const _black = Color(0xFF000000);
  static const _white = Color(0xFFFFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawColor(const Color(0xFF7F7F7F), BlendMode.src)
      ..translate(origin.dx, origin.dy);
    final double w = _screen.width, h = _screen.height;
    switch (kind) {
      case 'blocks':
        final int cols = (w / 40).ceil(), rows = (h / 40).ceil();
        for (var r = 0; r < rows; r++) {
          for (var c = 0; c < cols; c++) {
            final int i = r * cols + c;
            canvas.drawRect(
              Rect.fromLTWH(c * 40.0, r * 40.0, 40, 40),
              Paint()
                ..color = HSVColor.fromAHSV(
                  1,
                  (i * 47) % 360 * 1.0,
                  0.75,
                  0.95,
                ).toColor(),
            );
          }
        }
      case 'grid':
        canvas.drawColor(_white, BlendMode.src);
        for (var i = 0; i * 8.0 < w; i++) {
          canvas.drawRect(
            Rect.fromLTWH(i * 8.0, 0, 1, h),
            Paint()..color = i % 5 == 0 ? const Color(0xFFE0003A) : _black,
          );
        }
        for (var i = 0; i * 8.0 < h; i++) {
          canvas.drawRect(
            Rect.fromLTWH(0, i * 8.0, w, 1),
            Paint()..color = i % 5 == 0 ? const Color(0xFF0060E0) : _black,
          );
        }
      case 'stripes':
        for (var i = 0; i < 44; i++) {
          canvas.drawRect(
            Rect.fromLTWH(i * w / 44, 0, w / 44, h),
            Paint()..color = i.isEven ? _black : _white,
          );
        }
      case 'rampx':
        canvas.drawRect(
          Offset.zero & _screen,
          Paint()
            ..shader = ui.Gradient.linear(Offset.zero, Offset(w, 0), <Color>[
              _black,
              _white,
            ]),
        );
      case 'vstripe8':
        canvas.drawColor(_white, BlendMode.src);
        for (var x = 0.0; x < w; x += 8) {
          canvas.drawRect(Rect.fromLTWH(x, 0, 4, h), Paint()..color = _black);
        }
      case 'dark':
        canvas.drawColor(const Color(0xFF15171C), BlendMode.src);
      case 'white':
        canvas.drawColor(_white, BlendMode.src);
      case final String flat when flat.startsWith('flat-'):
        canvas.drawColor(
          Color(0xFF000000 | int.parse(flat.substring(5), radix: 16)),
          BlendMode.src,
        );
      default:
        break;
    }
    if (band) {
      canvas.drawRect(
        Rect.fromLTWH(-origin.dx, h - 123 - 24, size.width, 24),
        Paint()..color = _white,
      );
    }
  }

  @override
  bool shouldRepaint(_Background oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.origin != origin ||
      oldDelegate.band != band;
}

/// The catalog's presentation page with the package's presentations.
class _Present extends StatefulWidget {
  const _Present({required this.options});

  final Map<String, String> options;

  @override
  State<_Present> createState() => _PresentState();
}

class _PresentState extends State<_Present> {
  final GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();
  final lgw.GlassPopoverController _popover = lgw.GlassPopoverController();

  String get _kind => widget.options['kind'] ?? 'sheet';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Timer(const Duration(milliseconds: 500), _show);
    });
  }

  void _show() {
    final BuildContext context = _navigator.currentContext!;
    void none() {}
    switch (_kind) {
      case 'alert':
        lgw.GlassDialog.show<void>(
          context: context,
          title: 'Title',
          message: 'A message',
          actions: <lgw.GlassDialogAction>[
            lgw.GlassDialogAction(label: 'OK', onPressed: none),
            lgw.GlassDialogAction(
              label: 'Delete',
              isDestructive: true,
              onPressed: none,
            ),
            lgw.GlassDialogAction(label: 'Cancel', onPressed: none),
          ],
        );
      case 'actionsheet':
        lgw.showGlassConfirmationDialog<void>(
          context: context,
          title: 'Title',
          message: 'A message',
          actions: <lgw.GlassConfirmationDialogAction>[
            lgw.GlassConfirmationDialogAction(label: 'OK', onPressed: none),
            lgw.GlassConfirmationDialogAction(
              label: 'Delete',
              isDestructive: true,
              onPressed: none,
            ),
          ],
        );
      case 'popover':
        _popover.open();
      default:
        lgw.GlassModalSheet.show<void>(
          context: context,
          builder: (BuildContext context) => Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Sheet',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.43,
                  color: CupertinoColors.label.resolveFrom(context),
                ),
              ),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool dark = widget.options['style'] == 'dark';
    final Brightness brightness = dark ? Brightness.dark : Brightness.light;
    const TextStyle dimmed = TextStyle(fontSize: 15, color: Color(0xCC868686));
    const Widget anchor = SizedBox(
      width: 100,
      height: 44,
      child: Padding(
        padding: EdgeInsets.only(left: 25, top: 13),
        child: Text('Anchor', style: dimmed),
      ),
    );
    return CupertinoApp(
      navigatorKey: _navigator,
      debugShowCheckedModeBanner: false,
      theme: CupertinoThemeData(brightness: brightness),
      builder: (BuildContext context, Widget? child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(platformBrightness: brightness),
        child: child!,
      ),
      home: Stack(
        children: <Widget>[
          Positioned.fill(
            child: CustomPaint(
              painter: _Pattern(widget.options['bg'] ?? 'blocks'),
            ),
          ),
          const Positioned(
            left: 41,
            top: 133,
            child: Text('Show', style: dimmed),
          ),
          Positioned(
            left: 170,
            top: 400,
            child: _kind == 'popover'
                ? lgw.GlassPopover(
                    controller: _popover,
                    popoverWidth: 240,
                    popoverHeight: 160,
                    trigger: anchor,
                    contentBuilder:
                        (BuildContext context, VoidCallback close) => Align(
                          alignment: Alignment.topLeft,
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(
                              'Popover',
                              style: TextStyle(
                                fontSize: 17,
                                letterSpacing: -0.43,
                                color: CupertinoColors.label.resolveFrom(
                                  context,
                                ),
                              ),
                            ),
                          ),
                        ),
                  )
                : anchor,
          ),
        ],
      ),
    );
  }
}

/// The catalog's PatternView (menus_comparison.dart's): 44pt blocks, hue
/// stepping 47 degrees, saturation 0.6, brightness 0.95.
class _Pattern extends CustomPainter {
  _Pattern(this.background);

  final String background;

  @override
  void paint(Canvas canvas, Size size) {
    if (background == 'white') {
      canvas.drawColor(const Color(0xFFFFFFFF), BlendMode.src);
      return;
    }
    const double block = 44;
    var i = 0;
    for (var y = 0.0; y < size.height; y += block) {
      for (var x = 0.0; x < size.width; x += block) {
        canvas.drawRect(
          Rect.fromLTWH(x, y, block, block),
          Paint()
            ..color = HSVColor.fromAHSV(
              1,
              ((i * 47) % 360).toDouble(),
              0.6,
              0.95,
            ).toColor(),
        );
        i++;
      }
    }
  }

  @override
  bool shouldRepaint(_Pattern oldDelegate) =>
      oldDelegate.background != background;
}

const Map<String, IconData> _symbols = <String, IconData>{
  'trash': CupertinoIcons.trash,
  'square.and.arrow.up': CupertinoIcons.share,
  'doc.on.doc': CupertinoIcons.doc_on_doc,
  'star': CupertinoIcons.star,
  'folder': CupertinoIcons.folder,
  'plus': CupertinoIcons.add,
  'ellipsis': CupertinoIcons.ellipsis,
};

/// The catalog's menus page: the ellipsis button with a pull-down menu.
class _Menus extends StatelessWidget {
  const _Menus({required this.items});

  final String items;

  @override
  Widget build(BuildContext context) {
    void none() {}
    return CupertinoApp(
      debugShowCheckedModeBanner: false,
      home: Stack(
        children: <Widget>[
          Positioned.fill(child: CustomPaint(painter: _Pattern('blocks'))),
          // The rest of the catalog's page, which the menu's glass refracts:
          // the tiles and labels as menus_comparison.dart draws them, the
          // other buttons as the package's.
          for (final (double x, double y, Color color)
              in <(double, double, Color)>[
                (40, 280, const Color(0xFF0088FF)),
                (260, 640, const Color(0xFFFF8D28)),
              ])
            Positioned(
              left: x,
              top: y,
              width: 140,
              height: 140,
              // The package's context menu, of the same items.
              child: lgw.GlassContextMenu(
                actions: <Widget>[
                  for (final String raw in items.split(','))
                    lgw.GlassContextMenuAction(
                      icon: raw.split('/').length > 1
                          ? Icon(_symbols[raw.split('/')[1]])
                          : null,
                      isDestructive: raw.endsWith('/d'),
                      onPressed: none,
                      child: Text(raw.split('/')[0].replaceAll('_', ' ')),
                    ),
                ],
                // A size of its own, which the menu's preview keeps.
                child: SizedBox.square(
                  dimension: 140,
                  child: ClipRSuperellipse(
                    borderRadius: const BorderRadius.all(Radius.circular(16)),
                    child: ColoredBox(
                      color: color,
                      child: const Center(
                        child: Text(
                          'Tile',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFFFFFFF),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          const Positioned(
            left: 20,
            top: 450,
            width: 251.67,
            height: 44,
            child: ColoredBox(
              color: Color(0xFFFFFFFF),
              child: Center(
                child: Text(
                  'Long-press for a context menu',
                  style: TextStyle(fontSize: 17, color: Color(0xFF000000)),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 300,
            top: 530,
            width: 110,
            height: 44,
            child: Center(
              child: Text(
                'Clear',
                style: TextStyle(fontSize: 17, color: Color(0xFF000000)),
              ),
            ),
          ),
          Positioned(
            left: 20,
            top: 200,
            child: lgw.GlassButton.custom(
              onTap: none,
              height: 34.33,
              shape: const lgw.LiquidRoundedSuperellipse(borderRadius: 17),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text('Menu', style: TextStyle(fontSize: 17)),
              ),
            ),
          ),
          Positioned(
            left: 440 - 20 - 34.33,
            top: 200,
            child: lgw.GlassIconButton(
              icon: const Icon(CupertinoIcons.add),
              size: 34.33,
              onPressed: none,
            ),
          ),
          Positioned(
            left: 200,
            top: 200,
            child: lgw.GlassPullDownButton(
              icon: const Icon(CupertinoIcons.ellipsis),
              buttonWidth: 34.33,
              buttonHeight: 34.33,
              items: <Widget>[
                for (final String raw in items.split(','))
                  lgw.GlassMenuItem(
                    title: raw.split('/')[0].replaceAll('_', ' '),
                    icon: raw.split('/').length > 1
                        ? Icon(_symbols[raw.split('/')[1]])
                        : null,
                    isDestructive: raw.endsWith('/d'),
                    onTap: none,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The catalog's root bars page with the package's navigation bar and
/// toolbar.
class _Bars extends StatefulWidget {
  const _Bars({required this.options});

  final Map<String, String> options;

  @override
  State<_Bars> createState() => _BarsState();
}

class _BarsState extends State<_Bars> {
  final lgw.GlassLargeTitleController _large = lgw.GlassLargeTitleController();
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: double.tryParse(widget.options['offset'] ?? '') ?? 0,
  );

  @override
  void dispose() {
    _large.dispose();
    _scroll.dispose();
    super.dispose();
  }

  static void _none() {}

  static Widget _icon(String part) =>
      Icon(_symbols[part.replaceFirst('i:', '')] ?? CupertinoIcons.circle);

  static String _text(String part) => part.substring(2).replaceAll('_', ' ');

  List<lgw.GlassBarItem> _items(String spec) => <lgw.GlassBarItem>[
    for (final String part in spec.split(','))
      if (part == '|')
        const lgw.GlassBarItem.spacer()
      else if (part.startsWith('t:'))
        lgw.GlassBarItem.text(title: _text(part), onTap: _none)
      else if (part.startsWith('p:'))
        lgw.GlassBarItem.text(
          title: _text(part),
          style: lgw.GlassBarItemStyle.prominent,
          onTap: _none,
        )
      else
        lgw.GlassBarItem.icon(icon: _icon(part), onTap: _none),
  ];

  List<Widget> _tools(String spec) => <Widget>[
    for (final String part in spec.split(','))
      if (part == '~')
        const Spacer()
      else
        lgw.GlassIconButton(icon: _icon(part), onPressed: _none),
  ];

  @override
  Widget build(BuildContext context) {
    final Map<String, String> o = widget.options;
    final String title = (o['title'] ?? 'List').replaceAll('_', ' ');
    final bool dark = o['style'] == 'dark';
    final Brightness brightness = dark ? Brightness.dark : Brightness.light;
    final String bg = o['bg'] ?? 'blocks';
    final bool large = o.containsKey('large');
    final Widget body;
    final double inset =
        double.tryParse(o['inset'] ?? '') ??
        MediaQueryData.fromView(View.of(context)).padding.top + 44;
    if (o.containsKey('scroll')) {
      body = SingleChildScrollView(
        controller: _scroll,
        child: Column(
          children: <Widget>[
            SizedBox(height: inset),
            SizedBox(
              height: 3000,
              width: double.infinity,
              child: CustomPaint(painter: _Pattern(bg)),
            ),
          ],
        ),
      );
    } else if (large) {
      body = CustomScrollView(
        controller: _large.scrollController,
        slivers: <Widget>[
          SliverToBoxAdapter(child: SizedBox(height: inset)),
          lgw.GlassLargeTitle(text: title, controller: _large),
        ],
      );
    } else {
      body = const SizedBox.expand();
    }
    return MediaQuery(
      data: MediaQueryData.fromView(
        View.of(context),
      ).copyWith(platformBrightness: brightness),
      child: CupertinoApp(
        debugShowCheckedModeBanner: false,
        theme: CupertinoThemeData(brightness: brightness),
        home: lgw.GlassScaffold(
          background: o.containsKey('scroll')
              ? const ColoredBox(color: Color(0xFFFFFFFF))
              : CustomPaint(painter: _Pattern(bg)),
          appBar: lgw.GlassAppBar.pinned(
            title: Text(title),
            actions: o['nav'] == null
                ? const <lgw.GlassBarItem>[]
                : _items(o['nav']!),
            largeTitleController: large ? _large : null,
            surfaceStyle: o.containsKey('fullblur')
                ? lgw.GlassAppBarSurfaceStyle.fullBlur
                : lgw.GlassAppBarSurfaceStyle.automatic,
          ),
          bottomBar: o['tool'] == null
              ? null
              : lgw.GlassToolbar(children: _tools(o['tool']!)),
          body: body,
        ),
      ),
    );
  }
}

/// The catalog's date picker page with the package's date picker.
class _DatePicker extends StatelessWidget {
  const _DatePicker({required this.options});

  final Map<String, String> options;

  @override
  Widget build(BuildContext context) {
    final List<double> at = (options['at'] ?? '32,200')
        .split(',')
        .map(double.parse)
        .toList();
    final List<String> spec = (options['date'] ?? '2026-11-14_09:41').split(
      RegExp('[-_:]'),
    );
    final value = DateTime(
      int.parse(spec[0]),
      int.parse(spec[1]),
      int.parse(spec[2]),
      int.parse(spec[3]),
      int.parse(spec[4]),
    );
    final bool inline = options.containsKey('inline');
    return CupertinoApp(
      debugShowCheckedModeBanner: false,
      home: Stack(
        children: <Widget>[
          Positioned.fill(child: CustomPaint(painter: _Pattern('blocks'))),
          Positioned(
            left: at[0],
            top: at[1],
            width: inline ? double.tryParse(options['width'] ?? '') : null,
            child: inline
                ? lgw.GlassDatePicker.graphical(initialDateTime: value)
                : lgw.GlassDatePicker.compact(initialDateTime: value),
          ),
        ],
      ),
    );
  }
}
