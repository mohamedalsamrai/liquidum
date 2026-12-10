part of 'glass.dart';

/// UIKit's inputs for glass of a style, by the short sides (points) of its
/// smallest and its largest shape, as its glass filter sets them (iOS 26.5).
/// A lone glass's are its own; a group's glass has one set for all its
/// shapes: the refraction and frost depth of its smallest, the blur of its
/// largest.
class _GlassOptics {
  _GlassOptics(double small, double large, GlassStyle style)
    : clear = style == GlassStyle.clear,
      inner = style == GlassStyle.clear
          ? math.min(small, 60)
          : math.min(0.8 * small, 60),
      innerHeight = style == GlassStyle.clear
          ? math.min(0.36 * small, 20)
          : math.min(0.25 * small, 20),
      frostDepth = math.max(small / 2, 1.5),
      heavySigma = style == GlassStyle.clear
          ? _clearHeavySigma
          : _heavySigma62 * _byHeight(large, _heavyScale),
      lightSigma = style == GlassStyle.clear
          ? _clearLightSigma
          : large <= 62
          ? _lightSigma62
          : math.sqrt(
              math.pow(_byHeight(large, _lightFit), 2) -
                  _lightFit62 * _lightFit62 +
                  _lightSigma62 * _lightSigma62,
            ),
      frostRamp = style == GlassStyle.clear
          ? _clearRamp
          : _ramp62 * _byHeight(small, _rampScale);

  final bool clear;

  /// The inward refraction at the edge and the depth it reaches (points).
  final double inner;
  final double innerHeight;

  /// How deep the frost reaches its full blur: the middle line.
  final double frostDepth;

  /// The frost: the heavy blur's sigma and the light one's (points), and
  /// the power along which the light one fades with depth. The bar's at
  /// 62pt (fitted to UIKit's frost there), scaled by height as UIKit's
  /// frost alone scales over stripes (iOS 26.5): blurrier, and fading
  /// sooner, past 64pt. Clear glass's heavy blur: UIKit's blur radius 1
  /// against 5/3 at 62pt.
  final double heavySigma;
  final double lightSigma;
  final double frostRamp;

  static const double _heavySigma62 = 2.9;

  // Clear glass's frost, the same at every height: UIKit's clear frost alone
  // blurs 1.67pt (asked of Impeller as 1.88, which blurs less than asked
  // below 3), and its light blur and ramp, against regular glass's at 62pt,
  // scale the bar's by 0.60 / 0.93 and 1.92 / 1.06.
  static const double _clearHeavySigma = 1.88;
  static const double _clearLightSigma = 0.30;
  static const double _clearRamp = 1.30;
  static const double _lightSigma62 = 0.46;
  static const double _ramp62 = 0.72;

  // (height, factor) on the 62pt values, from fits of UIKit's frost alone.
  static const List<(double, double)> _heavyScale = <(double, double)>[
    (62, 1),
    (64, 1.054),
    (66, 1.11),
    (70, 1.23),
    (80, 1.46),
    (90, 1.40),
    (160, 3.51),
  ];
  // UIKit's light frost alone (points, fitted over stripes): what it adds
  // to the bar's at 62pt is added here, in quadrature.
  static const double _lightFit62 = 0.93;
  static const List<(double, double)> _lightFit = <(double, double)>[
    (62, 0.93),
    (64, 0.95),
    (66, 0.97),
    (70, 1.00),
    (80, 1.15),
    (90, 1.36),
    (160, 2.66),
  ];
  static const List<(double, double)> _rampScale = <(double, double)>[
    (62, 1),
    (66, 0.97),
    (70, 0.88),
    (80, 0.64),
    (90, 0.48),
    (160, 0.40),
  ];

  // A table's value at height h: linear between its points, and from 160pt
  // on its last, as UIKit's inputs stop growing there.
  static double _byHeight(double h, List<(double, double)> table) {
    final (double h0, double f0) = table.first;
    final (double hn, double fn) = table.last;
    if (h <= 62) {
      // The bar's own fit holds below: only the heavy blur follows the
      // blur radius.
      return identical(table, _heavyScale)
          ? math.max(4 / 3, _radius(h)) / _radius(62)
          : 1;
    }
    if (h <= h0) {
      return f0;
    }
    if (h >= hn) {
      return fn;
    }
    for (var i = 1; i < table.length; i++) {
      final (double a, double fa) = table[i - 1];
      final (double b, double fb) = table[i];
      if (h <= b) {
        return fa + (fb - fa) * (h - a) / (b - a);
      }
    }
    return fn;
  }

  // UIKit's frost blur radius for glass h points tall.
  static double _radius(double h) => (h / 2 + 4) / 21;

  // The shadow (points): offset, sigma, center and reach, as the bar's.
  static const double shadowOffset = 8;
  static const double shadowSigma = 16.4;
  static const double shadowCenter = 0.85;
  static const double shadowReach = 39.06;

  // How far a popover's arrow reaches from its tip (points): to its base's
  // fillets, 13 back and 18.5 to either side (shaders/glass.frag).
  static const double arrowReach = 24;

  // The rim's curvature, as the bar's platter's.
  static const double rimCurvature = 0.7;

  // The widest light blur the frost pass draws in one pass (pixels of
  // sigma): its kernel reaches 2 pixels (glass_material.glsl's lightFrost).
  // Wider, as large glass's, it is blurred across in a pass before it, and
  // down in it.
  static const double shaderLightLimit = 2;

  // Clear glass's face: fixed, whatever is behind it.
  static const (double, double, double, double) clearFace = (0.075, 1.15, 0, 1);
  static const double clearChroma = 1.06;

  /// How much of large glass's bleed shows: none up to 64pt, then more with
  /// its height, faster in the dark appearance (UIKit's).
  /// (UIKit's stops growing at 160pt: half, or 0.8 dark.)
  static double bleedOpacity(double h, {required bool dark}) =>
      ((math.min(h, 160) - 64) / (dark ? 120 : 192)).clamp(0.0, 1.0);

  // The bleed's color, from the glass's (rows: to red, green, blue; columns:
  // from red, green, blue, and 1), plus [bleedDarkCurve] times its luma
  // squared in the dark appearance, and no brighter than [bleedLightCap] in
  // the light one. Fitted to UIKit's glass (iOS 26.5) with its bleed
  // opacity set to 0 and to 1, over color blocks, white, gray and black:
  // light on its alert (320 x 264, the screen dimmed behind it), within 0.6
  // to 2.5 levels; dark on the alert and on 360pt panels over an undimmed
  // screen, within 0.5 to 2.6 (the last fit, over blocks alone, was 3 to
  // 17 levels off over grays). UIKit computes it otherwise (a wide blur of
  // what is behind the glass, through a color matrix).
  static const List<List<double>> bleedLight = <List<double>>[
    <double>[0.586, 0.423, 0.100, -0.030],
    <double>[0.146, 0.748, 0.092, 0.054],
    <double>[0.143, 0.394, 0.540, -0.008],
  ];
  static const double bleedLightCap = 0.948;
  static const List<List<double>> bleedDark = <List<double>>[
    <double>[1.077, 1.074, 0.182, -0.195],
    <double>[0.380, 1.783, 0.187, -0.199],
    <double>[0.373, 1.080, 0.876, -0.197],
  ];
  static const double bleedDarkCurve = -2.072;
}

/// One shape of glass to draw: its box in the painting render object's
/// coordinates and its corner radius (points), its short side (points, in
/// its own coordinates), how materialized it is, whether it melts with the
/// others, and its tint.
class _GlassShape {
  const _GlassShape({
    required this.rect,
    required this.radius,
    this.bottomRadius,
    required this.height,
    required this.amount,
    required this.joins,
    required this.tint,
    this.press,
    this.toShape,
    this.material,
    this.labels = const <_RenderGlassLabel>[],
    this.arrow,
    this.box,
  });

  final Rect rect;
  final double radius;

  /// The bottom corners' radius, when it is not [radius].
  final double? bottomRadius;
  final double height;
  final double amount;
  final bool joins;
  final Color? tint;

  /// The glass's press, if it is interactive, and the transform from the
  /// glass's own coordinates to the painting render object's.
  final _GlassPress? press;
  final Matrix4? toShape;

  /// A gray material over the glass: color gain, luma weight, offset,
  /// opacity (UIKit's, for some glass buttons).
  final _GlassMaterial? material;

  /// The vibrant labels on the glass, which its pass draws.
  final List<_RenderGlassLabel> labels;

  /// A popover's arrow (the first shape's only).
  final _GlassArrow? arrow;

  /// The glass this shape is, when not the painting render object itself:
  /// a group's, which can move within the group without the group painting
  /// again (in a list that scrolls inside it). [rect] is its box, through
  /// [toShape].
  final RenderBox? box;

  /// This shape, its glass now at [to] in the painting render object.
  _GlassShape _movedTo(Matrix4 to) {
    final Rect moved = MatrixUtils.transformRect(to, Offset.zero & box!.size);
    final double scale = rect.height > 0 ? moved.height / rect.height : 1;
    return _GlassShape(
      rect: moved,
      radius: radius * scale,
      bottomRadius: bottomRadius == null ? null : bottomRadius! * scale,
      height: height,
      amount: amount,
      joins: joins,
      tint: tint,
      press: press,
      toShape: to,
      material: material,
      labels: labels,
      arrow: arrow,
      box: box,
    );
  }
}

/// Called each time glass places its shapes and the labels it draws, with
/// the render object painting them and their boxes on screen (physical
/// pixels). For tests.
@visibleForTesting
void Function(RenderObject owner, List<Rect> shapes, List<Rect> labels)?
debugOnGlassPlaced;

/// A popover's arrow on its glass: its tip (in the shape's coordinates, as
/// its rect) and the unit direction from the shape out to it.
typedef _GlassArrow = ({Offset tip, Offset direction});

/// A gray material over glass, as UIKit lays over some glass buttons: the
/// glass's color times [gain] plus its luma times [lumaWeight] plus
/// [offset], at [opacity].
typedef _GlassMaterial = ({
  double gain,
  double lumaWeight,
  double offset,
  double opacity,
});

/// The layers and shaders that draw one glass of up to eight shapes (a lone
/// glass, or a group's of one style): its frost into the backdrop, then the
/// glass over it.
class _GlassPasses {
  static const int maxShapes = 8;

  /// The most labels one glass draws (the rest draw themselves).
  static const int maxLabels = 8;

  // The widest the labels' atlas gets (pixels).
  static const int _maxAtlasWidth = 8192;

  // The labels' masks side by side, and each one's box in it (pixels).
  ui.Image? _atlas;
  List<ui.Image> _atlasMasks = const <ui.Image>[];
  List<Rect> _atlasBoxes = const <Rect>[];

  // An empty atlas, for glass without labels (the shader's sampler must be
  // set).
  static ui.Image? _noLabels;

  // One shader per pass: a shader image filter reads its uniforms only when
  // it is composited.
  _GlassUniforms? _glassPass;
  _GlassUniforms? _frostPass;
  _GlassUniforms? _acrossPass;
  _GlassUniforms? _shadowPass;
  _GlassUniforms? _capturePass;

  final LayerHandle<ScreenAnchorLayer> _anchor =
      LayerHandle<ScreenAnchorLayer>();
  final LayerHandle<ClipRectLayer> _frostClip = LayerHandle<ClipRectLayer>();
  final LayerHandle<ScreenSlotLayer> _frostSlot =
      LayerHandle<ScreenSlotLayer>();
  final LayerHandle<ClipRectLayer> _slotClip = LayerHandle<ClipRectLayer>();
  final LayerHandle<ClipPathLayer> _plainClip = LayerHandle<ClipPathLayer>();
  final LayerHandle<BackdropFilterLayer> _plainFilter =
      LayerHandle<BackdropFilterLayer>();
  final LayerHandle<GlassPassLayer> _frostHeavy = LayerHandle<GlassPassLayer>();
  final LayerHandle<GlassPassLayer> _frostLight = LayerHandle<GlassPassLayer>();
  final LayerHandle<ClipRectLayer> _glassClip = LayerHandle<ClipRectLayer>();
  // The glass's shadow, painted under its pass: an image of it, made when
  // its shapes change (what it was made for: _shadowKey), drawn where the
  // glass is (_shadowAt, in the painter's coordinates).
  final LayerHandle<PictureLayer> _shadowPicture = LayerHandle<PictureLayer>();
  ui.Image? _shadowImage;
  List<Object?> _shadowKey = const <Object?>[];
  Rect? _shadowAt;
  // How dark the shadow is: the image is made at full strength, and drawn
  // at this much (glass's appearance changes it as what is behind it
  // changes, as it scrolls).
  double _shadowStrength = 0;
  final Paint _shadowPaint = Paint();
  // The image has fewer pixels than the screen: drawn smoothed.
  final Paint _shadowDraw = Paint()..filterQuality = FilterQuality.low;
  // Its shadow's pixels per point: smooth (its sigma is 16pt), it needs few.
  static const double _shadowRatio = 0.5;
  // The read of what is behind the glass, taken before its shadow is
  // painted, for the glass pass: a pass that reads it and draws one pixel
  // as it was, under the glass. With no read to share, its own.
  final BackdropKey _glassCapture = BackdropKey();
  final LayerHandle<ClipRectLayer> _captureClip = LayerHandle<ClipRectLayer>();
  final LayerHandle<GlassReadLayer> _captureLayer =
      LayerHandle<GlassReadLayer>();
  final LayerHandle<GlassPassLayer> _glassLayer = LayerHandle<GlassPassLayer>();
  final LayerHandle<ClipRectLayer> _ownFrost = LayerHandle<ClipRectLayer>();
  final BackdropKey _frostCapture = BackdropKey();

  // The frost's clip as last painted, in the anchor's coordinates.
  Rect _frostBounds = Rect.zero;

  // The glass's frost in a backdrop's, if there.
  void _removeSlot() {
    _frostSlot.layer?.remove();
    _frostSlot.layer = null;
    _slotClip.layer = null;
  }

  // The reads [owner] (at [rect], global; [local] in its own coordinates)
  // shares: with the other glass over its backdrop, not when it is on other
  // glass; failing that, with the glass beside it (see _Siblings).
  GlassShare? _shareFor(
    RenderObject owner,
    Rect rect,
    Rect local, {
    required bool alone,
  }) {
    // A popover's glass reads its own shadow under it.
    if (owner is _RenderGlass && owner.arrow != null) {
      _leaveSiblings();
      return null;
    }
    var onGlass = false;
    for (RenderObject? o = owner.parent; o != null; o = o.parent) {
      if (o is _RenderGlass || o is _RenderGlassGroup) {
        onGlass = true;
        break;
      }
    }
    final GlassShare? share = onGlass ? null : glassShareFor(owner, rect);
    if (share != null) {
      _leaveSiblings();
      return share;
    }
    // Glass beside it shares with one set of passes for each glass: a
    // group drawing more (its regular and its clear glass) reads for itself.
    if (!alone) {
      _leaveSiblings();
      return null;
    }
    return _shareWithSiblings(owner, local);
  }

  // The glass this glass shares its reads with, beside it, if any.
  _Siblings? _siblings;
  RenderObject? _siblingOwner;

  // Glass this glass found its frost not drawn before it with, as a frame
  // was composited (see _keepFrost): it shares no more with it, rather than
  // finding so again in each frame. When the frost was not drawn at all,
  // only until the glass drawing it has drawn it again ([_Siblings.draws]
  // past [_avoidDraws]; -1 for good).
  _Siblings? _avoid;
  int _avoidDraws = -1;

  // Shares [owner]'s reads (its shapes' bounds [local], in its coordinates)
  // with the glass beside it, when it can.
  GlassShare? _shareWithSiblings(RenderObject owner, Rect local) {
    if (_avoid != null && _avoidDraws >= 0 && _avoid!.draws != _avoidDraws) {
      _avoid = null;
    }
    final _Siblings? siblings = _Siblings.join(
      owner,
      local,
      this,
      avoid: _avoid,
    );
    if (!identical(siblings, _siblings)) {
      _leaveSiblings();
    }
    _siblings = siblings;
    _siblingOwner = siblings == null ? null : owner;
    return siblings?.share;
  }

  // As a frame is composited: when the frost this glass shares with the
  // glass beside it would be drawn after it, or not at all (the glass
  // drawing it is not drawn, kept from an earlier frame behind a repaint
  // boundary of its own), or this glass now lies over other glass sharing
  // (one of them moved without painting, behind a repaint boundary), it
  // reads the screen for itself in this frame, and paints again to share
  // anew.
  void _keepFrost() {
    final ScreenAnchorLayer? anchor = _anchor.layer;
    final ScreenSlotLayer? slot = _frostSlot.layer;
    final RenderObject? owner = _siblingOwner;
    final _Siblings? siblings = _siblings;
    if (anchor == null || slot == null || owner == null || siblings == null) {
      return;
    }
    final bool frostKept =
        slot.attached &&
        drawnBefore(slot, anchor) &&
        !clippedApart(slot, anchor);
    if (frostKept && !siblings._overlapsOthers(owner)) {
      return;
    }
    anchor.beforeComposite = null;
    // Over other glass, it finds so again as it next paints.
    if (!frostKept) {
      siblings._missed = true;
      _avoid = siblings;
      _avoidDraws = slot.attached ? -1 : siblings.draws;
    }
    _leaveSiblings();
    _removeSlot();
    final GlassPassLayer heavy = _frostHeavy.layer!
      ..remove()
      ..backdropKey = _frostCapture;
    final GlassPassLayer light = _frostLight.layer!
      ..remove()
      ..backdropKey = _frostCapture;
    _glassLayer.layer?.backdropKey = _glassCapture;
    _captureLayer.layer?.backdropKey = _glassCapture;
    final ClipRectLayer frost =
        (_ownFrost.layer ??= ClipRectLayer(clipBehavior: Clip.hardEdge))
          ..clipRect = _frostBounds
          ..removeAllChildren()
          ..append(heavy)
          ..append(light);
    // Before its read, its shadow and its pass.
    final ClipRectLayer? glass = _glassClip.layer;
    final ClipRectLayer? capture = _captureClip.layer;
    final PictureLayer? shadow = _shadowPicture.layer;
    final List<Layer> after = <Layer>[
      if (capture != null && identical(capture.parent, anchor)) capture,
      if (shadow != null && identical(shadow.parent, anchor)) shadow,
      ?glass,
    ];
    frost.remove();
    for (final Layer l in after) {
      l.remove();
    }
    anchor.append(frost);
    after.forEach(anchor.append);
    _repaintNextFrame(owner);
  }

  void _leaveSiblings() {
    final _Siblings? siblings = _siblings;
    final RenderObject? owner = _siblingOwner;
    _siblings = null;
    _siblingOwner = null;
    if (siblings != null && owner != null) {
      siblings.leave(owner);
    }
  }

  // Where its glass is on screen (physical pixels) as this frame is
  // composited, from where its layer is now; null while it is not drawn.
  Rect? get _onScreen {
    final ScreenAnchorLayer? anchor = _anchor.layer;
    if (anchor == null || !anchor.attached) {
      return null;
    }
    return MatrixUtils.transformRect(
      anchor.toScreen,
      _frostBounds.shift(-anchor.origin),
    );
  }

  // The transforms to [owner] from the glass of each of [shapes] that is
  // not [owner] itself (a group's) and from each of [labels]: where they lie
  // within it now. Null if one is no longer under it.
  static List<Matrix4>? _within(
    RenderObject owner,
    List<_GlassShape> shapes,
    List<_RenderGlassLabel> labels,
  ) {
    final within = <Matrix4>[];
    for (final _GlassShape shape in shapes) {
      final RenderBox? box = shape.box;
      if (box != null) {
        final Matrix4? to = _toOwner(box, owner);
        if (to == null) {
          return null;
        }
        within.add(to);
      }
    }
    for (final _RenderGlassLabel label in labels) {
      final Matrix4? to = _toOwner(label, owner);
      if (to == null) {
        return null;
      }
      within.add(to);
    }
    return within;
  }

  // [object]'s transform to [owner]; null if it is no longer under it.
  static Matrix4? _toOwner(RenderObject object, RenderObject owner) {
    if (!object.attached) {
      return null;
    }
    RenderObject? o = object.parent;
    while (!identical(o, owner)) {
      if (o == null) {
        return null;
      }
      o = o.parent;
    }
    return object.getTransformTo(owner);
  }

  // Has [owner] paint again, from the next frame.
  static void _repaintNextFrame(RenderObject owner) {
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        if (owner.attached) {
          owner.markNeedsPaint();
        }
      })
      ..ensureVisualUpdate();
  }

  void clear() {
    _leaveSiblings();
    _avoid = null;
    _ownFrost.layer = null;
    _anchor.layer = null;
    _frostClip.layer = null;
    _removeSlot();
    _plainClip.layer = null;
    _plainFilter.layer = null;
    _frostHeavy.layer = null;
    _frostLight.layer = null;
    _glassClip.layer = null;
    _glassLayer.layer = null;
    _clearShadow();
  }

  void _clearShadow() {
    _shadowPicture.layer = null;
    _captureClip.layer = null;
    _captureLayer.layer = null;
    _shadowImage?.dispose();
    _shadowImage = null;
    _shadowKey = const <Object?>[];
    _shadowAt = null;
  }

  // Paints the shadow of the glass over [reach] (its shapes' bounds and the
  // shadow's reach around them, in the owner's coordinates; the owner
  // painting at [offset]), at [strength]: an image of it at full strength,
  // [ratio] pixels per point, made with [pass] set by [setFor] (given the
  // way from the owner's coordinates to the image's pixels) when what it
  // is made from ([key]) has changed since it was last made. Glass moving
  // on screen, or growing lighter or darker as it does, keeps it: its
  // shadow's shape is the same, and computing it again for each frame cost
  // more than the rest of the glass (iOS, #28).
  void _placeShadow(
    _GlassUniforms pass,
    Rect reach,
    Offset offset,
    double ratio,
    double strength,
    List<Object?> key,
    void Function(Matrix4 toImage) setFor,
  ) {
    final int width = (reach.width * ratio).ceil();
    final int height = (reach.height * ratio).ceil();
    if (width <= 0 || height <= 0) {
      _clearShadow();
      return;
    }
    ui.Image? image = _shadowImage;
    if (image == null || !listEquals(key, _shadowKey)) {
      setFor(
        Matrix4.diagonal3Values(ratio, ratio, 1)
          ..translateByDouble(-reach.left, -reach.top, 0, 1),
      );
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawRect(
        Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        _shadowPaint..shader = pass.shader,
      );
      final ui.Picture picture = recorder.endRecording();
      image = picture.toImageSync(width, height);
      picture.dispose();
      debugShadowImagesMade++;
      _shadowImage?.dispose();
      _shadowImage = image;
      _shadowKey = key;
      _shadowAt = null;
    }
    final Rect at = Rect.fromLTWH(
      reach.left + offset.dx,
      reach.top + offset.dy,
      width / ratio,
      height / ratio,
    );
    if (at == _shadowAt &&
        strength == _shadowStrength &&
        _shadowPicture.layer != null) {
      return;
    }
    _shadowAt = at;
    _shadowStrength = strength;
    _shadowDraw.color = Color.fromRGBO(0, 0, 0, strength.clamp(0.0, 1.0));
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawImageRect(
      image,
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      at,
      _shadowDraw,
    );
    (_shadowPicture.layer ??= PictureLayer(at)).picture = recorder
        .endRecording();
  }

  // A pixel, for the samplers of a pass that reads none.
  static final ui.Image _blankImage = () {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawPaint(Paint());
    final ui.Picture picture = recorder.endRecording();
    final ui.Image image = picture.toImageSync(1, 1);
    picture.dispose();
    return image;
  }();

  void dispose() {
    clear();
    _glassPass?.shader.dispose();
    _shadowPass?.shader.dispose();
    _capturePass?.shader.dispose();
    _frostPass?.shader.dispose();
    _acrossPass?.shader.dispose();
    _atlas?.dispose();
  }

  // The atlas of [masks], built again only when they change.
  ui.Image _labelAtlas(List<ui.Image> masks) {
    if (masks.isEmpty) {
      return _noLabels ??= () {
        final recorder = ui.PictureRecorder();
        Canvas(recorder);
        final ui.Picture picture = recorder.endRecording();
        final ui.Image image = picture.toImageSync(1, 1);
        picture.dispose();
        return image;
      }();
    }
    final ui.Image? atlas = _atlas;
    if (atlas != null && masks.length == _atlasMasks.length) {
      var same = true;
      for (var i = 0; i < masks.length; i++) {
        if (!identical(masks[i], _atlasMasks[i])) {
          same = false;
          break;
        }
      }
      if (same) {
        return atlas;
      }
    }
    // Side by side, 2 pixels apart, at whole pixels: the shader reads each
    // mask's texels as the label's own pass read its mask.
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final boxes = <Rect>[];
    var x = 0;
    var height = 1;
    for (final ui.Image mask in masks) {
      canvas.drawImage(mask, Offset(x.toDouble(), 0), Paint());
      boxes.add(
        Rect.fromLTWH(
          x.toDouble(),
          0,
          mask.width.toDouble(),
          mask.height.toDouble(),
        ),
      );
      x += mask.width + 2;
      height = math.max(height, mask.height);
    }
    final ui.Picture picture = recorder.endRecording();
    _atlas?.dispose();
    _atlas = picture.toImageSync(math.max(1, x), height);
    picture.dispose();
    _atlasMasks = List<ui.Image>.of(masks);
    _atlasBoxes = boxes;
    return _atlas!;
  }

  /// Paints [shapes] (in [owner]'s coordinates, at most [maxShapes]) as one
  /// glass of [style], [owner] being painted at [offset]. Returns the labels
  /// on the shapes that its glass pass drew.
  Set<_RenderGlassLabel> paint(
    PaintingContext context,
    Offset offset,
    RenderBox owner,
    List<_GlassShape> shapes, {
    required GlassStyle style,
    required GlassAppearance appearance,
    required double spacing,
    required double devicePixelRatio,
    bool bleed = true,
    bool overlay = false,
    bool alone = true,
  }) {
    final ui.FragmentProgram? program = Glass._program.program;
    if (shapes.isEmpty || program == null) {
      clear();
      return const <_RenderGlassLabel>{};
    }
    final _GlassArrow? arrow = shapes.first.arrow;
    // The box [shapes] are drawn in, a popover's arrow's reach included.
    Rect boundsOf(List<_GlassShape> shapes) {
      Rect bounds = shapes.first.rect;
      for (final _GlassShape shape in shapes.skip(1)) {
        bounds = bounds.expandToInclude(shape.rect);
      }
      if (arrow != null) {
        bounds = bounds.expandToInclude(
          Rect.fromCircle(center: arrow.tip, radius: _GlassOptics.arrowReach),
        );
      }
      return bounds.shift(offset);
    }

    final Rect bounds = boundsOf(shapes);
    if (!ShaderProgram.filtersSupported) {
      _paintPlain(context, offset, owner, shapes, bounds, appearance);
      return const <_RenderGlassLabel>{};
    }
    _plainClip.layer = null;
    _plainFilter.layer = null;
    final _GlassUniforms glassPass = _glassPass ??= _GlassUniforms(
      program.fragmentShader(),
    );
    final _GlassUniforms frostPass = _frostPass ??= _GlassUniforms(
      program.fragmentShader(),
    );
    final _GlassUniforms acrossPass = _acrossPass ??= _GlassUniforms(
      program.fragmentShader(),
    );
    // Painted, not a filter: its samplers are set to an image it never
    // reads.
    final _GlassUniforms shadowPass = _shadowPass ??=
        _GlassUniforms(program.fragmentShader())
          ..shader.setImageSampler(0, _blankImage)
          ..shader.setImageSampler(1, _blankImage);
    // A frost pass with no glass: it draws what it reads as it was.
    final _GlassUniforms capturePass = _capturePass ??=
        _GlassUniforms(program.fragmentShader())
          ..pass.set(1, 1, 0, 0)
          ..shader.setImageSampler(1, _blankImage);

    double small = double.infinity;
    double large = 0;
    double amount = 0;
    for (final _GlassShape shape in shapes) {
      small = math.min(small, shape.height);
      large = math.max(large, shape.height);
      amount = math.max(amount, shape.amount);
    }
    final optics = _GlassOptics(small, large, style);
    final bool isClear = optics.clear;
    final (double, double, double, double) face = isClear
        ? _GlassOptics.clearFace
        : appearance.face;
    final (double, double, double) rim = appearance.platterRim;
    // (A popover's glass casts none: UIKit masks it to its outline; its
    // own shadow view lies under it.)
    final double shadow = isClear || arrow != null ? 0 : appearance.shadow;
    // How far past its shapes' bounds glass melting them together may reach:
    // their smooth union (see the shader's groupAt) bulges out by up to a
    // quarter of the spacing.
    final double melt = shapes.where((_GlassShape s) => s.joins).length > 1
        ? spacing / 4
        : 0;

    // The press: of the shape pressed most (one at a time, as fingers on
    // UIKit's glass), its wash, and its glow (a gaussian of the blurred
    // disk's size and peak, as the tab bar's).
    var pressed = -1;
    for (var i = 0; i < shapes.length; i++) {
      final _GlassPress? press = shapes[i].press;
      if (press != null &&
          press.amount > 0 &&
          (pressed < 0 || press.amount > shapes[pressed].press!.amount)) {
        pressed = i;
      }
    }
    // The shapes as they are placed: where they were as they painted, or
    // where they have moved within the owner since.
    var placedShapes = shapes;

    // A pass's uniforms, for the glass placed by toScreen (k capture pixels
    // to a point), and the press's glow there.
    void set(
      _GlassUniforms u,
      double pass,
      Matrix4 toScreen,
      double k,
      (double, double, double, double) glow,
    ) {
      u
        // UIKit's SDF elements' gradient ovalization: 0.5 for regular glass
        // over 64pt, and for all of a group whose largest glass is (none at
        // 64pt and below, nor for clear glass). The glass refracts along
        // that gradient.
        ..pass.set(
          pass,
          k,
          shapes.length.toDouble(),
          !isClear && large > 64 ? 0.5 : 0,
        )
        ..optics.set(
          optics.inner,
          optics.innerHeight,
          spacing * k,
          appearance.refraction,
        )
        ..frost.set(optics.frostDepth, optics.lightSigma, optics.frostRamp, 0)
        ..face.set(face.$1, face.$2, face.$3, face.$4)
        // The shadow, in its own pass, at full strength (it is drawn at
        // its own).
        ..rim.set(rim.$1, rim.$2, rim.$3, pass < 0 ? 1 : 0)
        ..shadow.set(
          _GlassOptics.shadowOffset,
          _GlassOptics.shadowSigma,
          _GlassOptics.shadowCenter,
          _GlassOptics.shadowReach,
        )
        ..more.set(
          isClear ? _GlassOptics.clearChroma : appearance.chroma,
          (pressed + 1).toDouble(),
          _GlassOptics.rimCurvature,
          pressed < 0 ? 0 : shapes[pressed].press!.wash,
        )
        ..glow.set(glow.$1, glow.$2, glow.$3, glow.$4)
        ..setBleed(
          appearance.isDark ? _GlassOptics.bleedDark : _GlassOptics.bleedLight,
          isClear || !bleed
              ? 0
              : _GlassOptics.bleedOpacity(large, dark: appearance.isDark),
          appearance.isDark ? 1 : _GlassOptics.bleedLightCap,
          appearance.isDark ? _GlassOptics.bleedDarkCurve : 0,
        );
      if (arrow == null) {
        u.arrow.set(0, 0, 0, 0);
      } else {
        final Offset tip = MatrixUtils.transformPoint(toScreen, arrow.tip);
        u.arrow.set(tip.dx, tip.dy, arrow.direction.dx, arrow.direction.dy);
      }
      for (var i = 0; i < maxShapes; i++) {
        if (i >= shapes.length) {
          u.shapes[i].set(0, 0, 0, 0);
          u.info[i].set(0, 0, 0, 0);
          u.materials[i].set(0, 0, 0, 0);
          continue;
        }
        final _GlassShape shape = placedShapes[i];
        final _GlassMaterial? m = shape.material;
        u.materials[i].set(
          m?.gain ?? 0,
          m?.lumaWeight ?? 0,
          m?.offset ?? 0,
          m?.opacity ?? 0,
        );
        final Rect global = MatrixUtils.transformRect(toScreen, shape.rect);
        u.shapes[i].set(
          global.center.dx,
          global.center.dy,
          global.width / 2,
          global.height / 2,
        );
        u.info[i].set(
          shape.radius * k,
          shape.amount,
          (shape.joins ? 1 : 0) + (shape.tint == null ? 0 : 2),
          (shape.bottomRadius ?? 0) * k,
        );
        u.setTint(i, GlassTint(shape.tint, darkAppearance: appearance.isDark));
      }
    }

    // The labels on the glass: the glass pass draws them over the glass, as
    // each one's own pass would through what is under it.
    final labels = <_RenderGlassLabel>[];
    final masks = <ui.Image>[];
    var atlasWidth = 0;
    for (final _GlassShape shape in shapes) {
      for (final _RenderGlassLabel label in shape.labels) {
        if (labels.length == maxLabels ||
            !label.attached ||
            !label._canBeHosted) {
          continue;
        }
        final ui.Image mask = label._glyphMask;
        if (atlasWidth + mask.width > _maxAtlasWidth) {
          continue;
        }
        atlasWidth += mask.width + 2;
        labels.add(label);
        masks.add(mask);
      }
    }
    final ui.Image atlas = _labelAtlas(masks);
    glassPass.shader.setImageSampler(1, atlas);
    frostPass.shader.setImageSampler(1, atlas);
    acrossPass.shader.setImageSampler(1, atlas);
    // Each label's glyph box, and the way from its coordinates to the
    // owner's: put together with the owner's to the screen before the box
    // is taken, so that turns that cancel out leave it as it was.
    final labelBoxes = <(Matrix4, Rect)>[
      for (final _RenderGlassLabel label in labels)
        (label.getTransformTo(owner), label._bounds),
    ];
    var placedLabels = labelBoxes;
    for (var i = 0; i < maxLabels; i++) {
      if (i >= labels.length) {
        glassPass.labelBoxes[i].set(0, 0, 0, 0);
        glassPass.labelMasks[i].set(0, 0, 0, 0);
        glassPass.labelColors[i].set(0, 0, 0, 0);
        continue;
      }
      final Rect inAtlas = _atlasBoxes[i];
      final (double, double, double, double) color = labels[i]._vibrantColor;
      glassPass.labelMasks[i].set(
        inAtlas.left / atlas.width,
        inAtlas.top / atlas.height,
        inAtlas.width / atlas.width,
        inAtlas.height / atlas.height,
      );
      glassPass.labelColors[i].set(color.$1, color.$2, color.$3, color.$4);
    }

    // The frost, into the backdrop: a heavy blur over the glass's bounds,
    // and the shader's light one over it, putting the backdrop back outside
    // the glass's frost, both from the backdrop as it was.
    final Matrix4 toRoot = owner.getTransformTo(null);
    final GlassShare? share = _shareFor(
      owner,
      MatrixUtils.transformRect(toRoot, bounds.shift(-offset)),
      bounds.shift(-offset),
      alone: alone,
    );
    final BackdropKey frostKey = share?.frostKey ?? _frostCapture;
    final GlassPassLayer heavy = (_frostHeavy.layer ??= GlassPassLayer())
      ..backdropKey = frostKey;
    final GlassPassLayer light = (_frostLight.layer ??= GlassPassLayer())
      ..backdropKey = frostKey;
    final GlassPassLayer glass = (_glassLayer.layer ??= GlassPassLayer())
      ..backdropKey = share?.glassKey ?? _glassCapture;

    // Where the glass is, for the passes: in the capture's pixels, the
    // physical pixels of the pass the backdrop is captured from. Placed as
    // it paints, and again by its anchor wherever its layers are composited
    // without it painting again (in a list that scrolls, on a page that
    // slides in).
    void place(Matrix4 toScreen) {
      final double k =
          (MatrixUtils.transformPoint(toScreen, const Offset(1, 0)) -
                  MatrixUtils.transformPoint(toScreen, Offset.zero))
              .distance;
      // Glass floating over content blurs a light blur wider than the
      // frost pass's own kernel reaches across, in a pass before it, and
      // down in it: cut to that kernel, it let the text under a popover, a
      // sheet or an alert be read. Other glass keeps the one pass, which
      // costs less. Decided for the scale it is placed at now, as the
      // shader's sigma is (a transition may scale it as it is composited).
      final bool wide =
          overlay &&
          optics.lightSigma * amount * k > _GlassOptics.shaderLightLimit;
      (double, double, double, double) glow = (0, 0, 0, 0);
      if (pressed >= 0) {
        final _GlassShape shape = placedShapes[pressed];
        final _GlassPress press = shape.press!;
        final Offset? center = press.glowCenter;
        if (center != null && press.glowAlpha > 0) {
          final Matrix4 toPixels = toScreen.clone()..multiply(shape.toShape!);
          final Offset c = MatrixUtils.transformPoint(toPixels, center);
          final double scale = MatrixUtils.transformRect(
            toPixels,
            const Rect.fromLTWH(0, 0, 1, 1),
          ).longestSide;
          final double r = scale * press.glowSize / 2;
          final double sigma = scale * press.glowSigma;
          final double peak = 1 - math.exp(-r * r / (2 * sigma * sigma));
          final double variance = r * r / (2 * peak);
          glow = (c.dx, c.dy, 1 / (2 * variance), press.glowAlpha * peak);
        }
      }
      set(frostPass, wide ? 3 : 1, toScreen, k, glow);
      if (wide) {
        set(acrossPass, 2, toScreen, k, glow);
      }
      set(glassPass, 0, toScreen, k, glow);
      if (shadow > 0) {
        final Rect reach = boundsOf(
          placedShapes,
        ).shift(-offset).inflate(_GlassOptics.shadowReach + 2 + melt);
        // A length to a 256th of a point: shapes moved together within the
        // owner (in a list that scrolls inside a group) keep their shadow.
        int q(double v) => (v * 256).round();
        _placeShadow(
          shadowPass,
          reach,
          offset,
          _shadowRatio,
          shadow,
          <Object?>[
            q(reach.width),
            q(reach.height),
            spacing,
            large,
            isClear,
            for (final _GlassShape s in placedShapes) ...<Object?>[
              q(s.rect.left - reach.left),
              q(s.rect.top - reach.top),
              q(s.rect.width),
              q(s.rect.height),
              s.radius,
              s.bottomRadius,
              s.amount,
              s.joins,
              s.tint == null,
            ],
          ],
          (Matrix4 toImage) => set(shadowPass, -1, toImage, _shadowRatio, glow),
        );
      } else {
        _clearShadow();
      }
      for (var i = 0; i < placedLabels.length; i++) {
        final (Matrix4 toOwner, Rect glyphs) = placedLabels[i];
        final Rect box = MatrixUtils.transformRect(
          toScreen.clone()..multiply(toOwner),
          glyphs,
        );
        glassPass.labelBoxes[i].set(box.left, box.top, box.width, box.height);
      }
      glassPass.frost.set(
        optics.frostDepth,
        optics.lightSigma,
        optics.frostRamp,
        labels.length.toDouble(),
      );
      final double sigma = optics.heavySigma * amount * k / devicePixelRatio;
      heavy.filter = ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma);
      light.filter = wide
          ? ui.ImageFilter.compose(
              outer: ShaderProgram.filter(frostPass.shader),
              inner: ShaderProgram.filter(acrossPass.shader),
            )
          : ShaderProgram.filter(frostPass.shader);
      glass.filter = ShaderProgram.filter(glassPass.shader);
      debugOnGlassPlaced?.call(
        owner,
        <Rect>[
          for (final _GlassShape shape in placedShapes)
            MatrixUtils.transformRect(toScreen, shape.rect),
        ],
        <Rect>[
          for (final (Matrix4 toOwner, Rect glyphs) in placedLabels)
            MatrixUtils.transformRect(
              toScreen.clone()..multiply(toOwner),
              glyphs,
            ),
        ],
      );
    }

    // The glass's own clip, around its shapes and where they melt together
    // (its shadow is painted under it, out to its reach).
    Rect glassClip(Rect bounds) => bounds.inflate(2 + melt);

    // The pixel its read is taken at: within its first shape, which the
    // glass pass covers in full.
    Rect captureAt(List<_GlassShape> shapes) => Rect.fromCenter(
      center: shapes.first.rect.center + offset,
      width: 1 / devicePixelRatio,
      height: 1 / devicePixelRatio,
    );

    // Moves the shapes and labels that moved within the owner without it
    // painting (a group's glass, as a list inside the group scrolls) to
    // where [within] has them, and the clips around them, before they are
    // placed again.
    void move(List<Matrix4> within) {
      var i = 0;
      placedShapes = <_GlassShape>[
        for (final _GlassShape shape in shapes)
          shape.box == null ? shape : shape._movedTo(within[i++]),
      ];
      placedLabels = <(Matrix4, Rect)>[
        for (final (Matrix4 _, Rect glyphs) in labelBoxes)
          (within[i++], glyphs),
      ];
      final Rect moved = boundsOf(placedShapes);
      _frostBounds = moved;
      _frostClip.layer?.clipRect = moved;
      _glassClip.layer?.clipRect = glassClip(moved);
      _slotClip.layer?.clipRect = moved.shift(-offset);
      _frostSlot.layer?.region = moved.shift(-offset);
      _captureClip.layer?.clipRect = captureAt(placedShapes);
    }

    final Matrix4 toScreen = Matrix4.diagonal3Values(
      devicePixelRatio,
      devicePixelRatio,
      1,
    )..multiply(toRoot);
    place(toScreen);
    final bool moves =
        labels.isNotEmpty || shapes.any((_GlassShape s) => s.box != null);
    final ScreenAnchorLayer anchor = (_anchor.layer ??= ScreenAnchorLayer())
      ..origin = offset
      ..onPlace = place
      ..within = moves ? (() => _within(owner, shapes, labels)) : null
      ..onMoveWithin = move
      ..placedFor(
        toScreen,
        within: moves
            ? <Matrix4>[
                for (final _GlassShape shape in shapes)
                  if (shape.box != null) shape.toShape!,
                for (final (Matrix4 toOwner, Rect _) in labelBoxes) toOwner,
              ]
            : null,
      );

    if (share == null) {
      _removeSlot();
    } else {
      // Drawn by the backdrop (or by the first glass beside it), with the
      // frost of the other glass over it, before any of the glass: in the
      // backdrop's coordinates, moved to where the glass is as each frame
      // is composited. Its heavy blur is drawn with the others blurred
      // alike (see HeavyBlursLayer), its light one over it here.
      final ScreenSlotLayer slot = (_frostSlot.layer ??= ScreenSlotLayer())
        ..anchor = anchor
        ..heavy = heavy
        ..region = bounds.shift(-offset);
      final ClipRectLayer clip = _slotClip.layer ??= ClipRectLayer();
      clip
        ..clipRect = bounds.shift(-offset)
        ..clipBehavior = Clip.hardEdge;
      if (heavy.parent != null || !identical(light.parent, clip)) {
        heavy.remove();
        light.remove();
        clip.append(light);
      }
      if (!identical(clip.parent, slot)) {
        clip.remove();
        slot.append(clip);
      }
      if (!identical(slot.parent, share.frosts)) {
        slot.remove();
        share.frosts.append(slot);
      }
    }

    // The frost of the glass beside it, when it is the first of that glass.
    final _Siblings? siblings = _siblings;
    if (share != null &&
        siblings != null &&
        identical(siblings.drawer, owner)) {
      context.addLayer(siblings.share.frosts);
    }
    _frostBounds = bounds;
    anchor.beforeComposite = share != null && siblings != null
        ? _keepFrost
        : null;

    // Then the glass, over its frost, and its shadow around it: from the
    // read the glass over the backdrop shares, when it does.
    context.pushLayer(anchor, (PaintingContext context, Offset _) {
      if (share == null) {
        _frostClip.layer = context.pushClipRect(true, Offset.zero, bounds, (
          PaintingContext context,
          Offset _,
        ) {
          context
            ..pushLayer(heavy, _paintNothing, Offset.zero)
            ..pushLayer(light, _paintNothing, Offset.zero);
        }, oldLayer: _frostClip.layer);
      } else {
        _frostClip.layer = null;
      }
      // Its read, then its shadow over what it read.
      final PictureLayer? shadowPicture = _shadowPicture.layer;
      if (shadowPicture != null) {
        final GlassReadLayer capture =
            (_captureLayer.layer ??= GlassReadLayer())
              ..backdropKey = glass.backdropKey
              ..filter = ShaderProgram.filter(capturePass.shader);
        _captureClip.layer = context.pushClipRect(
          true,
          Offset.zero,
          captureAt(placedShapes),
          (PaintingContext context, Offset _) {
            context.pushLayer(capture, _paintNothing, Offset.zero);
          },
          oldLayer: _captureClip.layer,
        );
        context.addLayer(shadowPicture);
      } else {
        _captureClip.layer = null;
        _captureLayer.layer = null;
      }
      _glassClip.layer = context.pushClipRect(
        true,
        Offset.zero,
        glassClip(bounds),
        (PaintingContext context, Offset _) {
          context.pushLayer(glass, _paintNothing, Offset.zero);
        },
        oldLayer: _glassClip.layer,
      );
    }, Offset.zero);
    return labels.toSet();
  }

  // Without shader filters: a plain frost in each shape.
  void _paintPlain(
    PaintingContext context,
    Offset offset,
    RenderObject owner,
    List<_GlassShape> shapes,
    Rect bounds,
    GlassAppearance appearance,
  ) {
    // Drawn in the owner's coordinates, it moves with the owner. Shapes that
    // move within it (a group's glass, in a list that scrolls inside the
    // group) have it paint again, a frame late.
    if (shapes.any((_GlassShape s) => s.box != null)) {
      final ScreenAnchorLayer anchor = (_anchor.layer ??= ScreenAnchorLayer())
        ..origin = offset
        ..onPlace = null
        ..within = (() => _within(owner, shapes, const <_RenderGlassLabel>[]))
        ..onMoveWithin = ((_) => _repaintNextFrame(owner))
        ..placedFor(
          null,
          within: <Matrix4>[
            for (final _GlassShape shape in shapes)
              if (shape.box != null) shape.toShape!,
          ],
        );
      context.pushLayer(anchor, (PaintingContext context, Offset _) {
        _paintPlainShapes(context, offset, shapes, bounds, appearance);
      }, Offset.zero);
    } else {
      _anchor.layer = null;
      _paintPlainShapes(context, offset, shapes, bounds, appearance);
    }
  }

  void _paintPlainShapes(
    PaintingContext context,
    Offset offset,
    List<_GlassShape> shapes,
    Rect bounds,
    GlassAppearance appearance,
  ) {
    _frostClip.layer = null;
    _frostHeavy.layer = null;
    _frostLight.layer = null;
    _glassClip.layer = null;
    _glassLayer.layer = null;
    _clearShadow();
    final Path path = Path();
    for (final _GlassShape shape in shapes) {
      final Radius top = Radius.circular(shape.radius);
      final Radius bottom = Radius.circular(shape.bottomRadius ?? shape.radius);
      path.addRRect(
        RRect.fromRectAndCorners(
          shape.rect.shift(offset),
          topLeft: top,
          topRight: top,
          bottomLeft: bottom,
          bottomRight: bottom,
        ),
      );
    }
    _plainClip.layer = context.pushClipPath(true, Offset.zero, bounds, path, (
      PaintingContext context,
      Offset _,
    ) {
      final BackdropFilterLayer layer =
          (_plainFilter.layer ??= BackdropFilterLayer())
            ..filter = ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8);
      context.pushLayer(layer, (PaintingContext context, Offset _) {
        context.canvas.drawPath(
          path,
          Paint()
            ..color = appearance.isDark
                ? const Color(0x99202024)
                : const Color(0x99F2F2F7),
        );
      }, Offset.zero);
    }, oldLayer: _plainClip.layer);
  }

  static void _paintNothing(PaintingContext context, Offset offset) {}
}

/// Glass side by side that shares its reads of the screen, as glass over a
/// backdrop's side does (see [GlassShare]): the frost of all of it is drawn
/// from one read, where the first of it paints, and its glass reads the
/// screen once, as the first of it does. On some GPUs each read copies the
/// whole screen.
///
/// The glass is in one container ([top]) that paints its children in order
/// (a row, column, stack, wrap or list), and glass joins when nothing it
/// reads changes between the first glass's reads and its own: it lies only
/// moved from the others in [top], over none of them, and over nothing
/// painted between the first glass and it; and nothing between it and
/// [top] paints under it (a decoration, a painter). Glass tries the widest
/// such container first.
class _Siblings {
  _Siblings._(this.top) {
    _frosts.layer = share.frosts;
  }

  static final Expando<_Siblings> _of = Expando<_Siblings>();

  /// The container all of this glass is in.
  final RenderObject top;

  final GlassShare share = GlassShare.siblings();

  // Kept while the glass shares: the frosts move with the glass drawing
  // them, and a layer taken out of the tree with no handle is disposed.
  final LayerHandle<ContainerLayer> _frosts = LayerHandle<ContainerLayer>();

  /// The glass drawing [share]'s frosts, before its own passes: the first
  /// of the glass in paint order.
  RenderObject? drawer;

  // The glass sharing, and its shapes' bounds (in its own coordinates).
  final Map<RenderObject, Rect> _members = <RenderObject, Rect>{};

  // The passes of each glass sharing.
  final Map<RenderObject, _GlassPasses> _passes =
      <RenderObject, _GlassPasses>{};

  // Whether its frosts were drawn in this frame, so far.
  bool _drawnThisFrame = false;

  /// In how many frames its frosts were drawn.
  int draws = 0;

  // Whether glass sharing them found its frosts not drawn before it, since
  // the glass drawing them last painted (see _GlassPasses._keepFrost).
  bool _missed = false;

  /// The glass [owner] (its shapes' bounds [local], in its coordinates)
  /// shares its reads with, now: null when it reads the screen for itself.
  static _Siblings? join(
    RenderObject owner,
    Rect local,
    _GlassPasses passes, {
    _Siblings? avoid,
  }) {
    final List<RenderObject> tops = _topsOf(owner);
    for (var i = tops.length - 1; i >= 0; i--) {
      final RenderObject top = tops[i];
      final _Siblings siblings = _of[top] ??= _Siblings._(top);
      if (identical(siblings, avoid)) {
        continue;
      }
      final _Siblings? joined = siblings._join(owner, local, passes);
      if (joined != null) {
        return joined;
      }
    }
    return null;
  }

  // The containers [owner] may share in, from the innermost out: those
  // painting their children in order, through wrappers that only paint
  // their child, up to a list's edge or anything else.
  static List<RenderObject> _topsOf(RenderObject owner) {
    final tops = <RenderObject>[];
    for (RenderObject? o = owner.parent; o != null; o = o.parent) {
      if (o is RenderFlex || o is RenderStack || o is RenderWrap) {
        tops.add(o);
      } else if (o is RenderSliverMultiBoxAdaptor) {
        tops.add(o);
        break;
      } else if (!_onlyPaintsChild(o)) {
        break;
      }
    }
    return tops;
  }

  _Siblings? _join(RenderObject owner, Rect local, _GlassPasses passes) {
    final Offset? shift = MatrixUtils.getAsTranslation(
      owner.getTransformTo(top),
    );
    if (shift == null) {
      return _refuse(owner);
    }
    final Rect here = local.shift(shift);
    _members.removeWhere(
      (RenderObject o, Rect _) => !o.attached || !_isUnder(o, top),
    );
    _passes.removeWhere(
      (RenderObject o, _GlassPasses _) => !_members.containsKey(o),
    );
    // Where the others are now: moved without painting, they may lie over
    // it since they joined.
    for (final MapEntry<RenderObject, Rect> other in _members.entries) {
      if (!identical(other.key, owner) &&
          MatrixUtils.transformRect(
            other.key.getTransformTo(top),
            other.value,
          ).overlaps(here)) {
        return _refuse(owner);
      }
    }
    final RenderObject? first = drawer;
    // It draws the frosts when it is the first of the glass in paint order.
    // After it, glass shares when the frosts were drawn before it in this
    // frame, or are kept in the tree as drawn earlier (the first glass
    // behind a repaint boundary of its own); as each frame is composited,
    // glass whose frosts are not drawn before it reads for itself.
    if (first == null ||
        identical(first, owner) ||
        !_members.containsKey(first) ||
        _paintsBefore(owner, first)) {
      if (first != null && !identical(first, owner)) {
        // The others check again what lies between it and them.
        _repaintOthers(owner);
      }
      drawer = owner;
      _drawn();
    } else if (!(_drawnThisFrame || (!_missed && share.frosts.attached)) ||
        _paintedBetween(first, owner, here)) {
      return _refuse(owner);
    }
    _members[owner] = local;
    _passes[owner] = passes;
    return this;
  }

  _Siblings? _refuse(RenderObject owner) {
    leave(owner);
    return null;
  }

  void _drawn() {
    _missed = false;
    if (!_drawnThisFrame) {
      _drawnThisFrame = true;
      draws++;
      SchedulerBinding.instance.addPostFrameCallback(
        (_) => _drawnThisFrame = false,
      );
    }
  }

  /// [owner] no longer shares: the others draw the frosts again, if it did.
  void leave(RenderObject owner) {
    _passes.remove(owner);
    if (_members.remove(owner) == null && !identical(drawer, owner)) {
      return;
    }
    if (identical(drawer, owner)) {
      drawer = null;
      share.frosts.remove();
      _repaintOthers(owner);
    }
  }

  // Whether [owner]'s glass lies over other glass sharing, on screen as
  // this frame is composited: one of them moved without painting (behind a
  // repaint boundary), and the reads it shares were taken before the other
  // was drawn. The glass drawing the frosts reads first, so it never does.
  bool _overlapsOthers(RenderObject owner) {
    if (identical(drawer, owner)) {
      return false;
    }
    final Rect? here = _passes[owner]?._onScreen;
    if (here == null) {
      return false;
    }
    for (final MapEntry<RenderObject, _GlassPasses> other in _passes.entries) {
      if (identical(other.key, owner)) {
        continue;
      }
      final Rect? there = other.value._onScreen;
      if (there != null && there.overlaps(here)) {
        return true;
      }
    }
    return false;
  }

  // Has the glass sharing, but [owner], paint again next frame.
  void _repaintOthers(RenderObject owner) {
    final List<RenderObject> others = <RenderObject>[
      for (final RenderObject o in _members.keys)
        if (!identical(o, owner)) o,
    ];
    if (others.isEmpty) {
      return;
    }
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        for (final RenderObject o in others) {
          if (o.attached) {
            o.markNeedsPaint();
          }
        }
      })
      ..ensureVisualUpdate();
  }

  // [o] and its ancestors up to [top].
  List<RenderObject> _chain(RenderObject o) {
    final chain = <RenderObject>[];
    for (RenderObject? p = o; p != null; p = p.parent) {
      chain.add(p);
      if (identical(p, top)) {
        break;
      }
    }
    return chain;
  }

  // Whether [a] is painted before [b], both in [top].
  bool _paintsBefore(RenderObject a, RenderObject b) {
    final List<RenderObject> aUp = _chain(a);
    final List<RenderObject> bUp = _chain(b);
    final Set<RenderObject> aSet = aUp.toSet();
    final int bAt = bUp.indexWhere(aSet.contains);
    if (bAt <= 0) {
      return false;
    }
    final RenderObject common = bUp[bAt];
    final int aAt = aUp.indexOf(common);
    if (aAt <= 0) {
      return false;
    }
    return _indexIn(common, aUp[aAt - 1]) < _indexIn(common, bUp[bAt - 1]);
  }

  // Whether something painted after [first]'s glass and before [glass]'s
  // reaches over [rect] (in [top]'s coordinates): what [first]'s ancestors
  // paint after it, the children between theirs in the one they share, and
  // what [glass]'s ancestors paint before it.
  bool _paintedBetween(RenderObject first, RenderObject glass, Rect rect) {
    final List<RenderObject> fUp = _chain(first);
    final List<RenderObject> gUp = _chain(glass);
    final Set<RenderObject> fSet = fUp.toSet();
    final int gAt = gUp.indexWhere(fSet.contains);
    if (gAt <= 0) {
      return true;
    }
    final RenderObject common = gUp[gAt];
    final int fAt = fUp.indexOf(common);
    bool over(RenderObject c) => _reaches(c, rect);
    // The first glass's own content, painted after its passes.
    var content = false;
    first.visitChildren((RenderObject c) => content = content || over(c));
    if (content) {
      return true;
    }
    for (var i = 0; i < fAt - 1; i++) {
      final RenderObject parent = fUp[i + 1];
      if (_childrenOf(
            parent,
          ).skipWhile((c) => !identical(c, fUp[i])).skip(1).any(over) ||
          (_paints(parent) && over(parent))) {
        return true;
      }
    }
    final int from = _indexIn(common, fUp[fAt - 1]);
    final int to = _indexIn(common, gUp[gAt - 1]);
    final List<RenderObject> between = _childrenOf(common);
    for (var i = from + 1; i < to; i++) {
      if (over(between[i])) {
        return true;
      }
    }
    for (var i = 0; i < gAt - 1; i++) {
      final RenderObject parent = gUp[i + 1];
      if (_childrenOf(
        parent,
      ).takeWhile((c) => !identical(c, gUp[i])).any(over)) {
        return true;
      }
    }
    return false;
  }

  // Where [box] paints of its own, in its coordinates: its size, with the
  // shadows of a decoration around it; null when that can't be told (a
  // painter, which may paint anywhere, or a shadow cast by elevation).
  static Rect? _paintExtent(RenderBox box) {
    final Rect size = Offset.zero & box.size;
    switch (box) {
      case final RenderCustomPaint b
          when b.painter != null || b.foregroundPainter != null:
        return null;
      case final RenderPhysicalModel b when b.elevation > 0:
        return null;
      case final RenderPhysicalShape b when b.elevation > 0:
        return null;
      case final RenderDecoratedBox b:
        final List<BoxShadow>? shadows;
        switch (b.decoration) {
          case final BoxDecoration d:
            shadows = d.boxShadow;
          case final ShapeDecoration d:
            shadows = d.shadows;
          default:
            return null;
        }
        var extent = size;
        for (final BoxShadow shadow in shadows ?? const <BoxShadow>[]) {
          extent = extent.expandToInclude(
            size
                .shift(shadow.offset)
                .inflate(shadow.spreadRadius + 3 * shadow.blurSigma),
          );
        }
        return extent;
    }
    return size;
  }

  /// The most render objects [_reaches] looks at in one subtree; past
  /// that, it takes the subtree as reaching anywhere.
  static const int _reachLimit = 400;

  // Whether [o] or anything under it is painted over [rect] (in [top]'s
  // coordinates): each box where it is drawn, its moves and transforms
  // between included, and the shadows it casts around it. Each box's
  // transform is its parent's and one step more: one walk to [top], for
  // [o], rather than one for each box.
  bool _reaches(RenderObject o, Rect rect) {
    var seen = 0;
    var over = false;
    void visit(RenderObject c, Matrix4 toTop) {
      if (over) {
        return;
      }
      if (++seen > _reachLimit) {
        over = true;
        return;
      }
      if (c is RenderBox && c.hasSize) {
        final Rect? extent = _paintExtent(c);
        if (extent == null ||
            MatrixUtils.transformRect(toTop, extent).overlaps(rect)) {
          over = true;
          return;
        }
      }
      c.visitChildren((RenderObject child) {
        if (!over) {
          final Matrix4 childToTop = toTop.clone();
          c.applyPaintTransform(child, childToTop);
          visit(child, childToTop);
        }
      });
    }

    visit(o, o.getTransformTo(top));
    return over;
  }

  static List<RenderObject> _childrenOf(RenderObject o) {
    final children = <RenderObject>[];
    o.visitChildren(children.add);
    return children;
  }

  static int _indexIn(RenderObject parent, RenderObject child) =>
      _childrenOf(parent).indexOf(child);

  static bool _isUnder(RenderObject o, RenderObject parent) {
    for (RenderObject? p = o.parent; p != null; p = p.parent) {
      if (identical(p, parent)) {
        return true;
      }
    }
    return false;
  }

  // Whether [o] paints something of its own.
  static bool _paints(RenderObject o) =>
      o is RenderDecoratedBox ||
      o is RenderCustomPaint ||
      o is RenderPhysicalModel ||
      o is RenderPhysicalShape;

  // Whether [o], between glass and a container it may share in, paints its
  // child and nothing of its own, with no clip, fade or filter: what glass
  // reads through it is what it reads beside it. (Moves are checked apart.)
  static bool _onlyPaintsChild(RenderObject o) =>
      o is RenderPadding ||
      o is RenderPositionedBox ||
      o is RenderConstrainedBox ||
      o is RenderLimitedBox ||
      o is RenderAspectRatio ||
      o is RenderIntrinsicWidth ||
      o is RenderIntrinsicHeight ||
      o is RenderPointerListener ||
      o is RenderMouseRegion ||
      o is RenderIgnorePointer ||
      o is RenderAbsorbPointer ||
      o is RenderSemanticsAnnotations ||
      o is RenderSemanticsGestureHandler ||
      o is RenderBlockSemantics ||
      o is RenderMergeSemantics ||
      o is RenderExcludeSemantics ||
      o is RenderIndexedSemantics ||
      o is RenderMetaData ||
      o is RenderAnnotatedRegion ||
      o is RenderRepaintBoundary ||
      o is RenderOffstage ||
      o is RenderTransform ||
      o is RenderFractionalTranslation ||
      o is _RenderPressTransform ||
      o is _RenderHidden ||
      o.runtimeType == RenderProxyBox;
}

/// A [Glass]: alone, it draws its own glass; in a [GlassGroup], the group
/// draws it, and it paints only its child.
class _RenderGlass extends RenderProxyBox {
  _RenderGlass({
    required this._style,
    required this._radius,
    this._bottomRadius,
    this._bleeds = true,
    this._overlay = false,
    required this._tint,
    required this._visible,
    required this._presence,
    required this.appearance,
    this.onLook,
    required this._hub,
    required this._repaint,
    required this._press,
    required this._material,
    required this._devicePixelRatio,
    this._hidden = false,
    this._presenceCurved = true,
    this._arrow,
  });

  final GlassAppearance appearance;

  /// Called after a frame in which the glass's size changed its look.
  VoidCallback? onLook;
  final _GlassPasses _passes = _GlassPasses();

  /// The vibrant labels on the glass, drawn by its pass.
  final Set<_RenderGlassLabel> _labels = <_RenderGlassLabel>{};

  /// A gray material over the glass, if any.
  _GlassMaterial? get material => _material;
  _GlassMaterial? _material;
  set material(_GlassMaterial? value) {
    if (value != _material) {
      _material = value;
      _changed();
    }
  }

  /// The glass's press, if it is interactive.
  _GlassPress? get press => _press;
  _GlassPress? _press;
  set press(_GlassPress? value) {
    if (value == _press) {
      return;
    }
    if (attached) {
      _press?.removeListener(_changed);
      value?.addListener(_changed);
    }
    _press = value;
    _changed();
  }

  GlassStyle get style => _style;
  GlassStyle _style;
  set style(GlassStyle value) {
    if (value != _style) {
      _style = value;
      _changed();
    }
  }

  double? get radius => _radius;
  double? _radius;
  set radius(double? value) {
    if (value != _radius) {
      _radius = value;
      _changed();
    }
  }

  /// The bottom corners' radius, when it differs from [radius].
  double? get bottomRadius => _bottomRadius;
  double? _bottomRadius;
  set bottomRadius(double? value) {
    if (value != _bottomRadius) {
      _bottomRadius = value;
      _changed();
    }
  }

  /// Whether large glass shows its bleed (a sheet's does not).
  bool get bleeds => _bleeds;
  bool _bleeds;
  set bleeds(bool value) {
    if (value != _bleeds) {
      _bleeds = value;
      _changed();
    }
  }

  /// Whether it floats over content: its light blur is blurred in full.
  bool get overlay => _overlay;
  bool _overlay;
  set overlay(bool value) {
    if (value != _overlay) {
      _overlay = value;
      _changed();
    }
  }

  Color? get tint => _tint;
  Color? _tint;
  set tint(Color? value) {
    if (value != _tint) {
      _tint = value;
      _changed();
    }
  }

  /// Whether the glass is meant to show: while it dematerializes, it stands
  /// apart from its group.
  bool get visible => _visible;
  bool _visible;
  set visible(bool value) {
    if (value != _visible) {
      _visible = value;
      _changed();
    }
  }

  Animation<double> get presence => _presence;
  Animation<double> _presence;
  set presence(Animation<double> value) {
    if (value == _presence) {
      return;
    }
    if (attached) {
      _presence.removeListener(_changed);
      value.addListener(_changed);
    }
    _presence = value;
    _changed();
  }

  /// How materialized the glass is: UIKit's ease in and out of its
  /// presence.
  double get amount => _hidden
      ? 0
      : _presenceCurved
      ? Curves.easeInOut.transform(_presence.value)
      : _presence.value.clamp(0.0, 1.0);

  /// Whether [presence] is eased (Glass.visible) or drawn as it is.
  bool get presenceCurved => _presenceCurved;
  bool _presenceCurved;
  set presenceCurved(bool value) {
    if (value != _presenceCurved) {
      _presenceCurved = value;
      _changed();
    }
  }

  /// Hidden at once (no dematerializing): while a menu that grew out of
  /// this glass is open, the menu's morph draws it.
  bool get hidden => _hidden;
  bool _hidden;
  set hidden(bool value) {
    if (value != _hidden) {
      _hidden = value;
      _changed();
    }
  }

  _GlassHub? get hub => _hub;
  _GlassHub? _hub;
  set hub(_GlassHub? value) {
    if (value == _hub) {
      return;
    }
    if (attached) {
      _hub?.remove(this);
      value?.add(this);
    }
    _hub = value;
    _passes.clear();
    markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  /// A popover's arrow, which its popover sets as it lays out.
  ValueListenable<_GlassArrow?>? get arrow => _arrow;
  ValueListenable<_GlassArrow?>? _arrow;
  set arrow(ValueListenable<_GlassArrow?>? value) {
    if (value == _arrow) {
      return;
    }
    if (attached) {
      _arrow?.removeListener(markNeedsPaint);
      value?.addListener(markNeedsPaint);
    }
    _arrow = value;
    markNeedsPaint();
  }

  Listenable get repaint => _repaint;
  Listenable _repaint;
  set repaint(Listenable value) {
    if (value == _repaint) {
      return;
    }
    if (attached) {
      _repaint.removeListener(markNeedsPaint);
      value.addListener(markNeedsPaint);
    }
    _repaint = value;
  }

  double get devicePixelRatio => _devicePixelRatio;
  double _devicePixelRatio;
  set devicePixelRatio(double value) {
    if (value != _devicePixelRatio) {
      _devicePixelRatio = value;
      markNeedsPaint();
    }
  }

  void _changed() {
    markNeedsPaint();
    _hub?.changed();
  }

  /// The glass's corner radius (points).
  double get cornerRadius {
    final double capsule = size.shortestSide / 2;
    return math.min(_radius ?? capsule, capsule);
  }

  @override
  bool get alwaysNeedsCompositing => _hub == null;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _repaint.addListener(markNeedsPaint);
    _arrow?.addListener(markNeedsPaint);
    _presence.addListener(_changed);
    _press?.addListener(_changed);
    _hub?.add(this);
  }

  @override
  void detach() {
    _repaint.removeListener(markNeedsPaint);
    _arrow?.removeListener(markNeedsPaint);
    _presence.removeListener(_changed);
    _press?.removeListener(_changed);
    _hub?.remove(this);
    // Its frost may be in a backdrop's layer.
    _passes.clear();
    super.detach();
  }

  @override
  void dispose() {
    _passes.dispose();
    super.dispose();
  }

  @override
  void performLayout() {
    super.performLayout();
    if (_hub == null) {
      final bool wasDark = appearance.isDark;
      appearance.height = size.shortestSide;
      // Grown past 64pt (or back), it keeps the system's look (or reads the
      // backdrop again): its content hears of it after this frame.
      final VoidCallback? look = onLook;
      if (appearance.isDark != wasDark && look != null) {
        SchedulerBinding.instance
          ..addPostFrameCallback((_) => look())
          ..ensureVisualUpdate();
      }
    } else {
      _hub!.changed();
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final _GlassHub? hub = _hub;
    if (hub == null) {
      final double amount = this.amount;
      final Set<_RenderGlassLabel> hosted = _passes.paint(
        context,
        offset,
        this,
        <_GlassShape>[
          if (!size.isEmpty && amount > 0)
            _GlassShape(
              rect: Offset.zero & size,
              radius: cornerRadius,
              bottomRadius: _bottomRadius == null
                  ? null
                  : math.min(_bottomRadius!, size.shortestSide / 2),
              height: size.shortestSide,
              amount: amount,
              joins: true,
              tint: _tint,
              press: _press,
              toShape: Matrix4.identity(),
              material: _material,
              labels: _labels.toList(),
              arrow: _arrow?.value,
            ),
        ],
        style: _style,
        appearance: appearance,
        spacing: 0,
        devicePixelRatio: _devicePixelRatio,
        bleed: _bleeds,
        overlay: _overlay,
      );
      for (final _RenderGlassLabel label in _labels) {
        label._setHosted(hosted.contains(label));
      }
    } else {
      // The group draws its glass, where it is as each frame is composited.
      _passes.clear();
    }
    super.paint(context, offset);
  }
}

/// A [GlassGroup]: draws its glass, a glass per style of up to eight shapes,
/// before its child.
class _RenderGlassGroup extends RenderProxyBox {
  _RenderGlassGroup({
    required this.hub,
    required this._spacing,
    required this.appearance,
    required this.clearAppearance,
    required this._repaint,
    required this._devicePixelRatio,
  });

  final _GlassHub hub;
  final GlassAppearance appearance;

  /// The appearance of the group's clear glass: the system's (UIKit draws
  /// it as a glass group of its own, which does not follow the backdrop).
  final GlassAppearance clearAppearance;
  final List<_GlassPasses> _passes = <_GlassPasses>[];

  double get spacing => _spacing;
  double _spacing;
  set spacing(double value) {
    if (value != _spacing) {
      _spacing = value;
      markNeedsPaint();
    }
  }

  Listenable get repaint => _repaint;
  Listenable _repaint;
  set repaint(Listenable value) {
    if (value == _repaint) {
      return;
    }
    if (attached) {
      _repaint.removeListener(markNeedsPaint);
      value.addListener(markNeedsPaint);
    }
    _repaint = value;
  }

  double get devicePixelRatio => _devicePixelRatio;
  double _devicePixelRatio;
  set devicePixelRatio(double value) {
    if (value != _devicePixelRatio) {
      _devicePixelRatio = value;
      markNeedsPaint();
    }
  }

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    hub.group = this;
    _repaint.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    if (hub.group == this) {
      hub.group = null;
    }
    _repaint.removeListener(markNeedsPaint);
    for (final _GlassPasses passes in _passes) {
      passes.clear();
    }
    super.detach();
  }

  @override
  void dispose() {
    for (final _GlassPasses passes in _passes) {
      passes.dispose();
    }
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final regular = <_GlassShape>[];
    final clear = <_GlassShape>[];
    // Whether a member floats over content (a menu, in its morph's group):
    // the group's glass then blurs its light blur in full, as the member's.
    var overlay = false;
    for (final _RenderGlass glass in hub.members) {
      if (!glass.attached || !glass.hasSize || glass.size.isEmpty) {
        continue;
      }
      final Matrix4 toGroup = glass.getTransformTo(this);
      final Rect rect = MatrixUtils.transformRect(
        toGroup,
        Offset.zero & glass.size,
      );
      final double amount = glass.amount;
      if (amount <= 0) {
        continue;
      }
      overlay = overlay || glass.overlay;
      (glass.style == GlassStyle.clear ? clear : regular).add(
        _GlassShape(
          rect: rect,
          radius: glass.cornerRadius * rect.height / glass.size.height,
          bottomRadius: glass.bottomRadius == null
              ? null
              : math.min(glass.bottomRadius!, glass.size.shortestSide / 2) *
                    rect.height /
                    glass.size.height,
          height: glass.size.shortestSide,
          amount: amount,
          joins: glass.visible,
          tint: glass.tint,
          press: glass.press,
          toShape: toGroup,
          material: glass.material,
          labels: glass._labels.toList(),
          box: glass,
        ),
      );
    }
    // The group's appearance follows its largest regular glass.
    if (regular.isNotEmpty) {
      appearance.height = regular
          .map((_GlassShape s) => s.height)
          .reduce(math.max);
    }
    var used = 0;
    final hosted = <_RenderGlassLabel>{};
    final bool alone =
        (regular.length + _GlassPasses.maxShapes - 1) ~/
                _GlassPasses.maxShapes +
            (clear.length + _GlassPasses.maxShapes - 1) ~/
                _GlassPasses.maxShapes <=
        1;
    void draw(List<_GlassShape> shapes, GlassStyle style) {
      for (var i = 0; i < shapes.length; i += _GlassPasses.maxShapes) {
        if (used == _passes.length) {
          _passes.add(_GlassPasses());
        }
        hosted.addAll(
          _passes[used++].paint(
            context,
            offset,
            this,
            shapes.sublist(
              i,
              math.min(i + _GlassPasses.maxShapes, shapes.length),
            ),
            style: style,
            appearance: style == GlassStyle.clear
                ? clearAppearance
                : appearance,
            spacing: _spacing,
            devicePixelRatio: _devicePixelRatio,
            overlay: overlay,
            alone: alone,
          ),
        );
      }
    }

    draw(regular, GlassStyle.regular);
    draw(clear, GlassStyle.clear);
    for (var i = used; i < _passes.length; i++) {
      _passes[i].clear();
    }
    for (final _RenderGlass glass in hub.members) {
      for (final _RenderGlassLabel label in glass._labels) {
        label._setHosted(hosted.contains(label));
      }
    }
    super.paint(context, offset);
  }
}

/// Named bindings into the glass shader.
class _GlassUniforms {
  _GlassUniforms(this.shader)
    : pass = shader.getUniformVec4('uPass'),
      optics = shader.getUniformVec4('uOptics'),
      face = shader.getUniformVec4('uFace'),
      rim = shader.getUniformVec4('uRim'),
      shadow = shader.getUniformVec4('uShadow'),
      more = shader.getUniformVec4('uMore'),
      frost = shader.getUniformVec4('uFrost'),
      glow = shader.getUniformVec4('uGlow'),
      arrow = shader.getUniformVec4('uArrow'),
      shapes = shader.getUniformVec4Array('uShapes'),
      info = shader.getUniformVec4Array('uShapeInfo'),
      tints = shader.getUniformVec4Array('uShapeTints'),
      bleed = shader.getUniformVec4Array('uBleed'),
      materials = shader.getUniformVec4Array('uShapeMaterials'),
      labelBoxes = shader.getUniformVec4Array('uLabelBoxes'),
      labelMasks = shader.getUniformVec4Array('uLabelMasks'),
      labelColors = shader.getUniformVec4Array('uLabelColors');

  final ui.FragmentShader shader;
  final ui.UniformVec4Slot pass;
  final ui.UniformVec4Slot optics;
  final ui.UniformVec4Slot face;
  final ui.UniformVec4Slot rim;
  final ui.UniformVec4Slot shadow;
  final ui.UniformVec4Slot more;
  final ui.UniformVec4Slot frost;
  final ui.UniformVec4Slot glow;
  final ui.UniformVec4Slot arrow;
  final ui.UniformArray<ui.UniformVec4Slot> shapes;
  final ui.UniformArray<ui.UniformVec4Slot> info;
  final ui.UniformArray<ui.UniformVec4Slot> tints;
  final ui.UniformArray<ui.UniformVec4Slot> materials;
  final ui.UniformArray<ui.UniformVec4Slot> bleed;
  final ui.UniformArray<ui.UniformVec4Slot> labelBoxes;
  final ui.UniformArray<ui.UniformVec4Slot> labelMasks;
  final ui.UniformArray<ui.UniformVec4Slot> labelColors;

  void setBleed(
    List<List<double>> matrix,
    double opacity,
    double cap,
    double curve,
  ) {
    for (var i = 0; i < 3; i++) {
      bleed[i].set(matrix[i][0], matrix[i][1], matrix[i][2], matrix[i][3]);
    }
    bleed[3].set(opacity, cap, curve, 0);
  }

  /// Shape [i]'s tint: one color (no gradient).
  void setTint(int i, GlassTint t) {
    tints[2 * i].set(t.bright[0], t.bright[1], t.bright[2], t.alpha);
    tints[2 * i + 1].set(t.dark[0], t.dark[1], t.dark[2], 0);
  }
}

/// How many images of glass's shadow have been made (for tests).
@visibleForTesting
int debugShadowImagesMade = 0;
