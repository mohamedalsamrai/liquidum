part of 'glass.dart';

/// The sizes of UIKit's glass buttons (`UIButton.Configuration.buttonSize`).
///
/// The heights are for English. As UIKit's, a button with a label is taller
/// in languages whose system font has a taller line, by the device's
/// language: 4pt in Arabic, for example (see [GlassButton]).
enum GlassButtonSize {
  /// 28pt tall, 15pt text (as [small] on iOS 26).
  mini,

  /// 28pt tall, 15pt text.
  small,

  /// 34.33pt tall, 17pt text: UIKit's default.
  medium,

  /// 50.33pt tall, 17pt text.
  large,
}

/// UIKit's glass button (`UIButton.Configuration.glass()` and its kin): a
/// capsule of interactive [Glass] with a [label], an [icon] or both on it.
///
/// ```dart
/// GlassButton(label: 'Done', onPressed: save)
/// GlassButton(icon: CupertinoIcons.add, semanticLabel: 'Add', onPressed: add)
/// GlassButton(label: 'Buy', prominent: true, onPressed: buy)
/// GlassButton(icon: CupertinoIcons.ellipsis, menu: [
///   GlassMenuItem(label: 'Share', onPressed: share),
/// ])
/// ```
///
/// The four styles are UIKit's: [prominent] fills the glass with [tint]
/// (the system blue by default) under a white label (`prominentGlass()`);
/// [style] makes the glass clear (`clearGlass()`; `prominentClearGlass()`
/// grays clear glass a little, whatever the tint, as UIKit's).
///
/// The label is vibrant, as UIKit's: drawn from the glass under it, deeper
/// and darker, so it takes the colors behind the button.
///
/// Pressed, the glass swells, lightens and glows under the finger and
/// springs back when let go, as UIKit's (see [Glass.interactive]). With
/// neither [onPressed] nor [menu] the button is disabled: still glass, with
/// a faint label.
///
/// With a [menu], touching the button opens it, as UIKit's buttons that
/// show their menu as their primary action: a glass platter grows out of
/// the button with UIKit's liquid morph, and morphs back into it when a row
/// is chosen or the screen is tapped elsewhere. A finger can also slide
/// from the button onto a row and lift to choose it.
///
/// Sizes and spacing as UIKit's on iOS 26.5: a medium button is 34.33pt
/// tall with 12pt either side of its 17pt label, or a 34.33pt circle with
/// only an icon. As UIKit's, a button with a label is taller in languages
/// whose system font has a taller line, by the device's language (the
/// first of the platform's locales, not the app's): 4pt in Arabic,
/// Persian and Vietnamese, 6pt in Thai and Hindi, 9pt in Urdu, for
/// example.
class GlassButton extends StatelessWidget {
  /// A button with a [label], an [icon] or both, that calls [onPressed]
  /// when tapped, or opens [menu].
  const GlassButton({
    super.key,
    this.onPressed,
    this.menu,
    this.label,
    this.icon,
    this.semanticLabel,
    this.prominent = false,
    this.style = GlassStyle.regular,
    this.tint,
    this.size = GlassButtonSize.medium,
  }) : assert(label != null || icon != null, 'A label, an icon or both.');

  /// Called when the button is tapped; null (with no [menu]) disables it.
  final VoidCallback? onPressed;

  /// The menu the button opens when touched (instead of [onPressed]):
  /// [GlassMenuItem]s and [GlassMenuItem.divider]s.
  final List<GlassMenuItem>? menu;

  /// The button's text.
  final String? label;

  /// Shown before the label (as UIKit's image), or alone in a circle.
  final IconData? icon;

  /// What screen readers call the button, in place of [label]. A button
  /// with only an [icon] has no text of its own: without this, VoiceOver
  /// and TalkBack announce it as a button with no name.
  final String? semanticLabel;

  /// UIKit's prominent glass: filled with [tint], with a white label.
  final bool prominent;

  /// Regular glass (the default), or clear glass: UIKit's `clearGlass()`
  /// and `prominentClearGlass()`.
  final GlassStyle style;

  /// The fill of a [prominent] button: the system blue by default. UIKit's
  /// plain and clear glass buttons ignore it.
  final Color? tint;

  /// UIKit's button size: [GlassButtonSize.medium] by default.
  final GlassButtonSize size;

  bool get _enabled => onPressed != null || menu != null;

  static const double _iconGap = 6;

  // UIKit's metrics per size (iOS 26.5): the capsule's height with a label
  // (in English: see [_languageExtra]), the circle's with only an icon, the
  // padding either side, the text size and tracking, the icon's size and
  // the width UIKit gives it (its symbol's box, whatever the glyph). UIKit's
  // heights are whole pixels at 3x: 103 and 151 pixels.
  ({
    double height,
    double circle,
    double side,
    double font,
    double tracking,
    double icon,
    double iconBox,
  })
  get _metrics => switch (size) {
    GlassButtonSize.mini || GlassButtonSize.small => (
      height: 28,
      circle: 28,
      side: 10,
      font: 15,
      tracking: -0.23,
      icon: 19,
      iconBox: 20.33,
    ),
    GlassButtonSize.medium => (
      height: 103 / 3,
      circle: 103 / 3,
      side: 12,
      font: 17,
      tracking: -0.43,
      icon: 22,
      iconBox: 23,
    ),
    GlassButtonSize.large => (
      height: 151 / 3,
      circle: 151 / 3,
      side: 20,
      font: 17,
      tracking: -0.43,
      icon: 22,
      iconBox: 23,
    ),
  };

  // How much taller than in English UIKit makes a button with a label in
  // the device's language, whose system font has a taller line (iOS 26.5,
  // measured in 39 languages): for the 17pt label of medium and large
  // buttons, and the 15pt label of small and mini ones. Languages not
  // listed measured as English.
  static double _languageExtra(Locale locale, {required bool small}) =>
      switch (locale.languageCode) {
        'si' || 'hy' => small ? 2 : 7 / 3,
        'ar' ||
        'fa' ||
        'ps' ||
        'ckb' ||
        'ug' ||
        'sd' ||
        'vi' ||
        'ta' ||
        'ml' ||
        'or' => 4,
        'th' ||
        'lo' ||
        'hi' ||
        'mr' ||
        'ne' ||
        'bn' ||
        'gu' ||
        'pa' => small ? 5 : 6,
        'ur' || 'te' || 'kn' || 'my' || 'km' => small ? 23 / 3 : 9,
        _ => 0,
      };

  // The glass's fill: prominent glass's tint.
  Color? get _fill => prominent && _enabled && style == GlassStyle.regular
      ? (tint ?? GlassTabBarStyle.systemBlue)
      : null;

  // UIKit's gray materials (iOS 26.5): over prominent clear glass, a gray of
  // 0.22 of its luma plus 0.25, at 0.16; over disabled prominent glass, its
  // color with its luma pulled to about half (less 0.93 of it, plus 0.5), at
  // 0.45.
  _GlassMaterial? get _material {
    if (!prominent) {
      return null;
    }
    if (!_enabled) {
      return (gain: 1, lumaWeight: -0.926, offset: 0.498, opacity: 0.45);
    }
    if (style == GlassStyle.clear) {
      return (gain: 0, lumaWeight: 0.224, offset: 0.25, opacity: 0.16);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final m = _metrics;
    final bool round = label == null;
    final bool white = _fill != null;
    final Widget content = Builder(
      builder: (BuildContext context) {
        final bool dark =
            _glassIsDarkOf(context) ??
            MediaQuery.platformBrightnessOf(context) == Brightness.dark;
        return _GlassLabel(
          label: label,
          icon: icon,
          style: TextStyle(
            fontSize: m.font,
            fontWeight: FontWeight.w400,
            letterSpacing: m.tracking,
            decoration: TextDecoration.none,
          ),
          iconSize: m.icon,
          iconBox: m.iconBox,
          gap: _iconGap,
          side: round ? 0 : m.side,
          // UIKit's label colors: the label color (black on light glass,
          // white on dark), white on prominent glass, and the tertiary
          // label color (at its 0.3 alpha) when disabled.
          color: !_enabled
              ? (dark ? const Color(0xFFEBEBF5) : const Color(0xFF3C3C43))
              : white || dark
              ? const Color(0xFFFFFFFF)
              : const Color(0xFF000000),
          strength: _enabled ? 1 : 0.3,
          textScaler: MediaQuery.textScalerOf(context),
          devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
          press: _glassPressOf(context),
        );
      },
    );
    final double height = round
        ? m.circle
        : m.height +
              _languageExtra(
                View.of(context).platformDispatcher.locale,
                small: m.font < 17,
              );
    final Widget button = SizedBox(
      height: height,
      width: round ? m.circle : null,
      child: Glass._button(
        _material,
        style: style,
        tint: _fill,
        interactive: _enabled,
        child: content,
      ),
    );
    final List<GlassMenuItem>? items = menu;
    if (items != null) {
      return Semantics(
        button: true,
        label: semanticLabel ?? label,
        child: GlassMenuAnchor(
          items: () => items,
          sourceContent: Builder(
            builder: (BuildContext context) {
              final bool dark =
                  MediaQuery.platformBrightnessOf(context) == Brightness.dark;
              final Color color = white || dark
                  ? const Color(0xFFFFFFFF)
                  : const Color(0xFF000000);
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: round ? 0 : m.side),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    if (icon != null) Icon(icon, size: m.icon, color: color),
                    if (icon != null && label != null)
                      const SizedBox(width: _iconGap),
                    if (label != null)
                      Flexible(
                        child: Text(
                          label!,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.clip,
                          style: TextStyle(
                            fontSize: m.font,
                            letterSpacing: m.tracking,
                            color: color,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          child: button,
        ),
      );
    }
    return Semantics(
      button: true,
      enabled: _enabled,
      label: semanticLabel ?? label,
      child: GestureDetector(
        onTap: onPressed,
        behavior: HitTestBehavior.opaque,
        child: button,
      ),
    );
  }
}

/// Paints a glyph of [size] in [color] (a path drawn in place of an icon).
/// For Liquidum's bars; not exported.
typedef GlassGlyph = void Function(Canvas canvas, Size size, Color color);

/// Whether the [Glass] around [context] is dark now (null outside glass).
/// For Liquidum's bars; not exported.
bool? glassIsDarkOf(BuildContext context) => _glassIsDarkOf(context);

/// An icon, a label or both on glass, drawn as a glass button's are: through
/// the glass under them (UIKit's vibrant label), in the label color (black
/// on light glass, white on dark or [onTint] glass), faint when disabled,
/// and half as strong while the glass is pressed. For Liquidum's bars; not
/// exported.
class GlassVibrantLabel extends StatelessWidget {
  const GlassVibrantLabel({
    super.key,
    this.label,
    this.icon,
    required this.style,
    this.iconSize = 22,
    this.iconBox = 23,
    this.gap = 6,
    this.side = 0,
    this.enabled = true,
    this.onTint = false,
    this.glyph,
    this.glyphSize = Size.zero,
    this.fixedBox = false,
    this.strength = 1,
    this.pressFade = 0.5,
  });

  final String? label;
  final IconData? icon;

  /// How strongly the label shows, 0 to 1 (a bar item's highlight).
  final double strength;

  /// How much the label fades while its glass is pressed: a glass button's
  /// half; a bar item's 0.15 (the item under the finger fades of its own).
  final double pressFade;

  /// Whether the icon keeps [iconBox] as its width even when its glyph is
  /// wider (UIKit's bar items: their width is the symbol's box).
  final bool fixedBox;

  /// Drawn in place of [icon], in a box of [glyphSize].
  final GlassGlyph? glyph;
  final Size glyphSize;
  final TextStyle style;
  final double iconSize;

  /// The width given to the icon (UIKit's symbol box), or the glyph's if
  /// wider.
  final double iconBox;
  final double gap;

  /// Space either side.
  final double side;
  final bool enabled;

  /// On tinted (prominent) glass: white.
  final bool onTint;

  @override
  Widget build(BuildContext context) {
    final bool dark =
        _glassIsDarkOf(context) ??
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    return _GlassLabel(
      label: label,
      icon: icon,
      glyph: glyph,
      glyphSize: glyphSize,
      fixedBox: fixedBox,
      pressFade: pressFade,
      style: style.copyWith(decoration: TextDecoration.none),
      iconSize: iconSize,
      iconBox: iconBox,
      gap: gap,
      side: side,
      color: !enabled
          ? (dark ? const Color(0xFFEBEBF5) : const Color(0xFF3C3C43))
          : onTint || dark
          ? const Color(0xFFFFFFFF)
          : const Color(0xFF000000),
      strength: (enabled ? 1 : 0.3) * strength,
      textScaler: MediaQuery.textScalerOf(context),
      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
      press: _glassPressOf(context),
    );
  }
}

/// A glass button's icon and label, side by side and centered, drawn
/// vibrantly: through the glass under them, with [color] (plainly in
/// [color] where shader filters are not supported).
class _GlassLabel extends LeafRenderObjectWidget {
  const _GlassLabel({
    required this.label,
    required this.icon,
    this.glyph,
    this.glyphSize = Size.zero,
    this.fixedBox = false,
    this.pressFade = 0.5,
    required this.style,
    required this.iconSize,
    required this.iconBox,
    required this.gap,
    required this.side,
    required this.color,
    required this.strength,
    required this.textScaler,
    required this.devicePixelRatio,
    required this.press,
  });

  final String? label;
  final IconData? icon;
  final GlassGlyph? glyph;
  final Size glyphSize;
  final bool fixedBox;
  final double pressFade;
  final TextStyle style;
  final double iconSize;
  final double iconBox;
  final double gap;
  final double side;
  final Color color;
  final double strength;
  final TextScaler textScaler;
  final double devicePixelRatio;

  /// The glass's press: UIKit's label shows half as strongly while pressed
  /// (under the press's glow, which it does not take).
  final _GlassPressView? press;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGlassLabel()..configure(this);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderGlassLabel).configure(this);
  }
}

class _RenderGlassLabel extends RenderBox {
  static final ShaderProgram _program = ShaderProgram('vibrant.frag');

  // UIKit's vibrant matrix for labels on light glass (gain, luma weight),
  // and how much of it shows (iOS 26.5).
  static const double _gain = 1.5;
  static const double _lumaWeight = 1.4;
  static const double _scale = 0.69;
  static const double _offset = 0.9;

  // The mask is drawn this much finer than the screen, for the swell.
  static const double _maskScale = 1.5;

  final TextPainter _text = TextPainter(
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  );
  final TextPainter _icon = TextPainter(textDirection: TextDirection.ltr);
  _GlassLabel? _config;
  ui.Image? _mask;
  ui.FragmentShader? _shader;
  final LayerHandle<ScreenAnchorLayer> _anchor =
      LayerHandle<ScreenAnchorLayer>();
  final LayerHandle<ClipRectLayer> _clip = LayerHandle<ClipRectLayer>();
  final LayerHandle<BackdropFilterLayer> _filter =
      LayerHandle<BackdropFilterLayer>();

  _GlassPressView? _press;

  void configure(_GlassLabel c) {
    final _GlassLabel? old = _config;
    _config = c;
    if (c.press != _press) {
      if (attached) {
        _press?.listenable.removeListener(_invalidate);
        c.press?.listenable.addListener(_invalidate);
      }
      _press = c.press;
      _invalidate();
    }
    if (old == null ||
        old.label != c.label ||
        old.icon != c.icon ||
        old.glyph != c.glyph ||
        old.glyphSize != c.glyphSize ||
        old.fixedBox != c.fixedBox ||
        old.style != c.style ||
        old.iconSize != c.iconSize ||
        old.iconBox != c.iconBox ||
        old.gap != c.gap ||
        old.side != c.side ||
        old.color != c.color ||
        old.textScaler != c.textScaler ||
        old.devicePixelRatio != c.devicePixelRatio) {
      final IconData? icon = c.icon;
      _text.text = c.label == null
          ? null
          : TextSpan(
              text: c.label,
              style: c.style.copyWith(color: c.color),
            );
      _text.textScaler = c.textScaler;
      _icon.text = icon == null
          ? null
          : TextSpan(
              text: String.fromCharCode(icon.codePoint),
              style: TextStyle(
                inherit: false,
                color: c.color,
                fontSize: c.iconSize,
                fontFamily: icon.fontFamily,
                package: icon.fontPackage,
                fontFamilyFallback: icon.fontFamilyFallback,
                height: 1,
              ),
            );
      _icon.textScaler = c.textScaler;
      markNeedsLayout();
    } else if (old.strength != c.strength || old.pressFade != c.pressFade) {
      _invalidate();
    }
  }

  // ---- Drawn by the glass under it.

  // The glass the label is on: it draws the label with its glass, in the
  // same pass, instead of the label reading the screen again on its own.
  _RenderGlass? _glass;

  // Whether that glass drew the label when it last painted.
  bool _hosted = false;

  void _invalidate() {
    markNeedsPaint();
    _glass?._changed();
  }

  /// Called by the glass as it paints: whether it draws the label.
  void _setHosted(bool hosted) {
    if (hosted == _hosted) {
      return;
    }
    _hosted = hosted;
    // Painted after the glass this frame; if not (its layer kept), next.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (attached) {
        markNeedsPaint();
      }
    });
  }

  /// Whether the glass can draw the label now.
  bool get _canBeHosted =>
      _config != null &&
      hasSize &&
      _contentWidth > 0 &&
      ShaderProgram.filtersSupported;

  /// The label's glyphs, as an alpha mask of its glyph box.
  ui.Image get _glyphMask => _mask ??= _buildMask();

  /// The label's color times UIKit's offset (rgb) and its strength now.
  (double, double, double, double) get _vibrantColor {
    final Color color = _config!.color;
    return (_offset * color.r, _offset * color.g, _offset * color.b, _strength);
  }

  bool get _hasGlyph => _config!.glyph != null;

  bool get _hasIcon => _hasGlyph || _icon.text != null;

  // The icon's box: UIKit's symbol box, or the glyph if wider.
  double get _iconWidth => _hasGlyph
      ? _config!.glyphSize.width
      : _config!.fixedBox
      ? _config!.iconBox
      : math.max(_config!.iconBox, _icon.width);

  double get _iconHeight =>
      _hasGlyph ? _config!.glyphSize.height : _icon.height;
  bool get _hasText => _text.text != null;

  double get _contentWidth {
    final _GlassLabel c = _config!;
    var w = 0.0;
    if (_hasIcon) {
      w += _iconWidth;
    }
    if (_hasIcon && _hasText) {
      w += c.gap;
    }
    if (_hasText) {
      w += _text.width;
    }
    return w;
  }

  void _layoutPainters(double maxWidth) {
    final _GlassLabel c = _config!;
    if (_icon.text != null) {
      _icon.layout();
    }
    if (_hasText) {
      final double room =
          maxWidth - 2 * c.side - (_hasIcon ? _iconWidth + c.gap : 0);
      _text.layout(maxWidth: math.max(0, room));
    }
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      computeMaxIntrinsicWidth(height);

  @override
  double computeMaxIntrinsicWidth(double height) {
    _layoutPainters(double.infinity);
    return _contentWidth + 2 * _config!.side;
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) {
    _layoutPainters(width);
    return math.max(_hasText ? _text.height : 0, _hasIcon ? _iconHeight : 0);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    _layoutPainters(constraints.maxWidth);
    return _sizeFor(constraints);
  }

  Size _sizeFor(BoxConstraints constraints) {
    final double h = constraints.hasBoundedHeight
        ? constraints.maxHeight
        : math.max(_hasText ? _text.height : 0, _hasIcon ? _iconHeight : 0);
    return constraints.constrain(Size(_contentWidth + 2 * _config!.side, h));
  }

  @override
  void performLayout() {
    _layoutPainters(constraints.maxWidth);
    size = _sizeFor(constraints);
    _mask?.dispose();
    _mask = null;
    // The glass draws the new mask, where the label now is.
    _glass?._changed();
  }

  // Where the icon and label are painted: centered together.
  Offset get _iconAt => _hasGlyph
      ? Offset(
          (size.width - _contentWidth) / 2,
          (size.height - _iconHeight) / 2,
        )
      : Offset(
          (size.width - _contentWidth) / 2 + (_iconWidth - _icon.width) / 2,
          (size.height - _icon.height) / 2,
        );

  Offset get _textAt => Offset(
    (size.width - _contentWidth) / 2 +
        (_hasIcon ? _iconWidth + _config!.gap : 0),
    (size.height - _text.height) / 2,
  );

  // The box the glyphs are in, a little grown.
  Rect get _bounds => Rect.fromLTWH(
    (size.width - _contentWidth) / 2,
    0,
    _contentWidth,
    size.height,
  ).inflate(2);

  void _paintGlyphs(Canvas canvas, Offset offset) {
    final GlassGlyph? glyph = _config!.glyph;
    if (glyph != null) {
      final Offset at = offset + _iconAt;
      canvas
        ..save()
        ..translate(at.dx, at.dy);
      glyph(canvas, _config!.glyphSize, _config!.color);
      canvas.restore();
    } else if (_hasIcon) {
      _icon.paint(canvas, offset + _iconAt);
    }
    if (_hasText) {
      _text.paint(canvas, offset + _textAt);
    }
  }

  ui.Image _buildMask() {
    final Rect bounds = _bounds;
    final double k = _config!.devicePixelRatio * _maskScale;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(k)
      ..translate(-bounds.left, -bounds.top);
    _paintGlyphs(canvas, Offset.zero);
    final ui.Picture picture = recorder.endRecording();
    final ui.Image image = picture.toImageSync(
      math.max(1, (bounds.width * k).ceil()),
      math.max(1, (bounds.height * k).ceil()),
    );
    picture.dispose();
    return image;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _press?.listenable.addListener(_invalidate);
    for (RenderObject? o = parent; o != null; o = o.parent) {
      if (o is _RenderGlass) {
        _glass = o.._labels.add(this);
        o._changed();
        break;
      }
    }
  }

  @override
  void detach() {
    _press?.listenable.removeListener(_invalidate);
    _glass
      ?.._labels.remove(this)
      .._changed();
    _glass = null;
    _hosted = false;
    super.detach();
  }

  // The label's strength now: its own, halved while fully pressed (UIKit's
  // pressed glass button, iOS 26.5).
  double get _strength =>
      _config!.strength * (1 - _config!.pressFade * (_press?.amount ?? 0));

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final _GlassLabel c = _config!;
    final ui.FragmentProgram? program = _program.program;
    if (program == null) {
      _program.load().then((_) {
        if (attached) {
          markNeedsPaint();
        }
      });
    }
    if (program == null || !ShaderProgram.filtersSupported) {
      _anchor.layer = null;
      _clip.layer = null;
      _filter.layer = null;
      if (_strength < 1) {
        context.pushOpacity(offset, (_strength * 255).round(), (
          PaintingContext context,
          Offset offset,
        ) {
          _paintGlyphs(context.canvas, offset);
        });
      } else {
        _paintGlyphs(context.canvas, offset);
      }
      return;
    }
    if (_hosted) {
      // The glass under it draws it.
      _anchor.layer = null;
      _clip.layer = null;
      _filter.layer = null;
      return;
    }
    final ui.Image mask = _mask ??= _buildMask();
    final ui.FragmentShader shader = _shader ??= program.fragmentShader();
    final Rect bounds = _bounds.shift(offset);
    shader
      ..setFloat(6, _gain)
      ..setFloat(7, _lumaWeight)
      ..setFloat(8, _scale)
      ..setFloat(9, _strength)
      ..setFloat(10, _offset * c.color.r)
      ..setFloat(11, _offset * c.color.g)
      ..setFloat(12, _offset * c.color.b)
      ..setFloat(13, 0)
      ..setImageSampler(1, mask);
    final BackdropFilterLayer filter = _filter.layer ??= BackdropFilterLayer();
    // The mask's box in capture pixels: the label's box on screen, where it
    // is as each frame is composited (see ScreenAnchorLayer).
    final Rect glyphs = _bounds;
    void place(Matrix4 toScreen) {
      final Rect screen = MatrixUtils.transformRect(toScreen, glyphs);
      shader
        ..setFloat(2, screen.left)
        ..setFloat(3, screen.top)
        ..setFloat(4, screen.width)
        ..setFloat(5, screen.height);
      filter.filter = ShaderProgram.filter(shader);
    }

    final double dpr = c.devicePixelRatio;
    final Matrix4 toScreen = Matrix4.diagonal3Values(dpr, dpr, 1)
      ..multiply(getTransformTo(null));
    place(toScreen);
    final ScreenAnchorLayer anchor = (_anchor.layer ??= ScreenAnchorLayer())
      ..origin = offset
      ..onPlace = place
      ..placedFor(toScreen);
    context.pushLayer(anchor, (PaintingContext context, Offset _) {
      _clip.layer = context.pushClipRect(true, Offset.zero, bounds, (
        PaintingContext context,
        Offset _,
      ) {
        context.pushLayer(
          filter,
          (PaintingContext context, Offset offset) {},
          Offset.zero,
        );
      }, oldLayer: _clip.layer);
    }, Offset.zero);
  }

  @override
  void dispose() {
    _anchor.layer = null;
    _clip.layer = null;
    _filter.layer = null;
    _mask?.dispose();
    _shader?.dispose();
    _text.dispose();
    _icon.dispose();
    super.dispose();
  }
}
