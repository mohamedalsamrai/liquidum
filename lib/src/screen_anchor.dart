import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

/// Holds a painter's shader passes, and places them again wherever its
/// layer is composited.
///
/// A backdrop filter's shader reads and draws in the screen's pixels, not in
/// its layer's coordinates, so glass gives its passes where it is on screen
/// as it paints. A layer can move without its painter painting again,
/// though: a list's items as it scrolls and a page as it slides in are moved
/// behind their repaint boundaries, their layers kept. Passes placed only as
/// they painted would go on drawing where they were.
///
/// Before each frame is composited, Flutter goes over the whole layer tree to
/// find what changed. There this layer works out where its painter is on
/// screen: if it moved, it has [onPlace] place the passes again, and they
/// are drawn there in that frame. So too when what the painter draws moved
/// within the painter ([within]): a glass group's glass, in a list that
/// scrolls inside the group. A layer that didn't move is kept as it was
/// drawn, as any other.
class ScreenAnchorLayer extends ContainerLayer {
  /// Places the passes for `toScreen`, from the painter's coordinates to the
  /// screen's physical pixels: sets their shaders' uniforms, and their
  /// layers' filters again (a shader filter copies its shader's uniforms).
  void Function(Matrix4 toScreen)? onPlace;

  /// Where the painter's coordinates start in this layer's: the offset it
  /// was painted at.
  Offset origin = Offset.zero;

  /// Where what the painter draws lies in its own coordinates, when that can
  /// change without the painter painting again: the transforms to the
  /// painter from the glass of a group (moved by a list that scrolls inside
  /// the group), and from the labels a glass draws. Read, with where this
  /// layer is, before each frame is composited; null when they can't be read
  /// then, as for a glass that just left the tree (the painter paints again).
  List<Matrix4>? Function()? within;

  /// Moves what the painter draws to [within]'s transforms, when they
  /// changed since the passes were last placed, before [onPlace] places the
  /// passes again.
  void Function(List<Matrix4> within)? onMoveWithin;

  // What the passes were last placed for.
  Matrix4? _placed;
  List<Matrix4>? _placedWithin;

  // Whether a layer above it only knows where it puts its children as it is
  // composited (a FollowerLayer).
  bool _belowFollower = false;

  /// Notes that the painter placed its passes for [toScreen] as it painted,
  /// with what it draws where [within] has it. Without [toScreen] (it drew
  /// in its own coordinates), [onPlace] is called as it is first composited.
  void placedFor(Matrix4? toScreen, {List<Matrix4>? within}) {
    _placed = toScreen;
    _placedWithin = within;
  }

  /// What the passes were last placed for.
  @visibleForTesting
  Matrix4? get debugPlacedFor => _placed;

  /// The painter's coordinates to the screen's physical pixels, from where
  /// this layer is in the layer tree now.
  Matrix4 get toScreen {
    final (Matrix4 m, bool belowFollower) = _toScreen(this);
    _belowFollower = belowFollower;
    return m..translateByDouble(origin.dx, origin.dy, 0, 1);
  }

  /// Places the passes again if the painter has moved on screen, or what it
  /// draws within it, since they were last placed. Returns whether it did.
  bool follow() {
    final Matrix4 now = toScreen;
    final List<Matrix4>? inside = within?.call();
    final bool moved = inside != null && !_sameAll(_placedWithin, inside);
    final Matrix4? placed = _placed;
    if (placed != null && _same(placed, now) && !moved) {
      return false;
    }
    _placed = now;
    if (moved) {
      _placedWithin = inside;
      onMoveWithin?.call(inside);
    }
    onPlace?.call(now);
    return true;
  }

  /// Called first, before each frame this layer is in is composited: the
  /// painter can change its passes for that frame (see [drawnBefore]).
  VoidCallback? beforeComposite;

  // Called on every layer before each frame is composited, kept or not.
  @override
  void updateSubtreeNeedsAddToScene() {
    beforeComposite?.call();
    follow();
    // Under a follower, where it is is known only as the frame is
    // composited: it follows there, every frame.
    if (_belowFollower) {
      markNeedsAddToScene();
    }
    // The filters that placing set again are marked by now, so the layers
    // between this one and them (their clips) are drawn again too, rather
    // than kept as they were, old filters and all.
    super.updateSubtreeNeedsAddToScene();
  }

  @override
  void addToScene(ui.SceneBuilder builder) {
    if (_belowFollower && follow()) {
      super.updateSubtreeNeedsAddToScene();
    }
    super.addToScene(builder);
  }
}

/// Draws passes of [anchor]'s painter that lie elsewhere in the layer tree
/// (a glass's frost, drawn by the backdrop under it) where that painter is
/// in each frame, as [ScreenAnchorLayer] does its own, and clipped as it is:
/// by the clips the painter is under and this layer isn't (a list's, as it
/// scrolls).
///
/// Moved by an offset alone where it can be: a transform layer there would
/// keep the engine from sharing the backdrop's reads. While [anchor] is not
/// in the layer tree (its painter is not drawn), it draws nothing.
class ScreenSlotLayer extends ContainerLayer {
  /// The layer of the painter whose passes these are.
  ScreenAnchorLayer? anchor;

  /// The painter's heavy blur, drawn for it by the [HeavyBlursLayer] before
  /// it (with those of the other painters blurred alike), over [region] (in
  /// the painter's coordinates); null when it draws its own.
  GlassPassLayer? heavy;
  Rect? region;

  // From the painter's coordinates to this layer's parent's, as last drawn;
  // null while it draws nothing.
  Matrix4? _drawn;

  // The painter's clips, as last drawn.
  List<_Clip> _drawnClips = const <_Clip>[];

  /// The clips it last drew its passes under, in the painter's coordinates:
  /// each a [Rect], [RRect], [RSuperellipse] or [Path].
  @visibleForTesting
  List<Object> get debugClips => <Object>[
    for (final _Clip clip in _drawnClips) clip.shape,
  ];

  // The clips the painter is drawn under now that this layer is not, in the
  // painter's coordinates.
  List<_Clip> _clips() {
    final ScreenAnchorLayer? anchor = this.anchor;
    final Matrix4? toPainter = anchor == null
        ? null
        : Matrix4.tryInvert(anchor.toScreen);
    if (anchor == null || toPainter == null) {
      return const <_Clip>[];
    }
    final mine = <Layer>{};
    for (Layer? l = this; l != null; l = l.parent) {
      mine.add(l);
    }
    return <_Clip>[
      for (
        ContainerLayer? l = anchor.parent;
        l != null && !mine.contains(l);
        l = l.parent
      )
        ?_Clip.of(l, toPainter),
    ];
  }

  // Where it draws now: null while its painter is not drawn.
  Matrix4? _where() {
    final ScreenAnchorLayer? anchor = this.anchor;
    final ContainerLayer? parent = this.parent;
    if (anchor == null || !anchor.attached || parent == null) {
      return null;
    }
    final Matrix4? fromScreen = Matrix4.tryInvert(_toScreen(parent).$1);
    return fromScreen?..multiply(anchor.toScreen);
  }

  // Called on every layer before each frame is composited, kept or not.
  @override
  void updateSubtreeNeedsAddToScene() {
    final ScreenAnchorLayer? anchor = this.anchor;
    if (anchor != null && anchor.attached) {
      // This frame's place, though the painter's own layers come after
      // this one.
      anchor.follow();
    }
    final Matrix4? where = _where();
    final Matrix4? drawn = _drawn;
    if (where == null ? drawn != null : drawn == null || !_same(where, drawn)) {
      markNeedsAddToScene();
    } else if (where != null && !_Clip.sameAll(_clips(), _drawnClips)) {
      markNeedsAddToScene();
    }
    super.updateSubtreeNeedsAddToScene();
  }

  @override
  void addToScene(ui.SceneBuilder builder) {
    final Matrix4? where = _where();
    _drawn = where;
    if (where == null) {
      // Nothing, and nothing kept to be drawn again.
      _drawnClips = const <_Clip>[];
      engineLayer = null;
      return;
    }
    final Offset? shift = _asOffset(where);
    final ui.EngineLayer? old = engineLayer;
    if (shift != null) {
      engineLayer = builder.pushOffset(
        shift.dx,
        shift.dy,
        oldLayer: old is ui.OffsetEngineLayer ? old : null,
      );
    } else {
      engineLayer = builder.pushTransform(
        where.storage,
        oldLayer: old is ui.TransformEngineLayer ? old : null,
      );
    }
    final List<_Clip> clips = _drawnClips = _clips();
    for (final _Clip clip in clips) {
      clip.push(builder);
    }
    addChildrenToScene(builder);
    for (var i = 0; i < clips.length; i++) {
      builder.pop();
    }
    builder.pop();
  }

  @override
  void applyTransform(Layer? child, Matrix4 transform) {
    final Matrix4? drawn = _drawn;
    if (drawn != null) {
      transform.multiply(drawn);
    }
  }
}

/// The heavy blurs of the [ScreenSlotLayer]s after it in its parent: one
/// backdrop filter for each blur, over all the regions blurred alike (each
/// where its slot draws, clipped as it is), instead of one for each slot.
///
/// A backdrop filter is drawn in passes of its own, a blur in three more:
/// glass side by side would draw four for each. Drawn first, from the read
/// the slots' passes share, as their own heavy blurs were.
class HeavyBlursLayer extends ContainerLayer {
  // Each blur's layers, reused frame to frame (kept by handle: a layer
  // taken out of the tree with none is disposed).
  final List<LayerHandle<ClipRectLayer>> _groups =
      <LayerHandle<ClipRectLayer>>[];

  /// The regions it blurs, by blur, as last composited (for tests).
  @visibleForTesting
  List<Path> get debugRegions => <Path>[
    for (final LayerHandle<ClipRectLayer> g in _groups)
      if (g.layer!.parent != null)
        (g.layer!.firstChild! as ClipPathLayer).clipPath!,
  ];

  @override
  void dispose() {
    for (final LayerHandle<ClipRectLayer> g in _groups) {
      g.layer = null;
    }
    _groups.clear();
    super.dispose();
  }

  // What the regions were last worked out from: kept while it holds.
  List<Object?> _drawnFrom = const <Object?>[];

  @override
  void updateSubtreeNeedsAddToScene() {
    // Where each slot after it is now, clipped as it is, with its blur.
    final from = <Object?>[];
    final slots = <(ScreenSlotLayer, Matrix4, List<_Clip>)>[];
    for (Layer? l = nextSibling; l != null; l = l.nextSibling) {
      if (l is! ScreenSlotLayer) {
        continue;
      }
      final GlassPassLayer? heavy = l.heavy;
      final ScreenAnchorLayer? anchor = l.anchor;
      if (heavy == null || l.region == null || heavy.filter == null) {
        continue;
      }
      if (anchor != null && anchor.attached) {
        anchor.follow();
      }
      final Matrix4? where = l._where();
      if (where == null) {
        continue;
      }
      final List<_Clip> clips = l._clips();
      slots.add((l, where, clips));
      from.addAll(<Object?>[
        heavy.filter,
        heavy.backdropKey,
        l.region,
        where,
        clips.length,
        for (final _Clip clip in clips) ...<Object?>[
          clip.behavior,
          clip.source,
          clip.toPainter,
        ],
      ]);
    }
    if (!listEquals(from, _drawnFrom)) {
      _drawnFrom = from;
      _place(slots);
    }
    super.updateSubtreeNeedsAddToScene();
  }

  // One clip and blur for each blur, over the regions of [slots] it blurs:
  // regions under an antialiased clip apart, clipped antialiased as theirs.
  void _place(List<(ScreenSlotLayer, Matrix4, List<_Clip>)> slots) {
    final regions = <(ui.ImageFilter, bool), Path>{};
    final keys = <(ui.ImageFilter, bool), BackdropKey?>{};
    for (final (ScreenSlotLayer slot, Matrix4 where, List<_Clip> clips)
        in slots) {
      final GlassPassLayer heavy = slot.heavy!;
      final bool smooth = clips.any((_Clip c) => c.behavior != Clip.hardEdge);
      final group = (heavy.filter!, smooth);
      final Path path = regions[group] ??= Path();
      keys[group] ??= heavy.backdropKey;
      // Moved, and clipped by rects (a list's viewport): a rect.
      final Offset? shift = _asOffset(where);
      Rect? rect = shift == null ? null : slot.region!;
      for (final _Clip clip in clips) {
        final Object shape = clip.shape;
        rect = rect != null && shape is Rect ? rect.intersect(shape) : null;
      }
      if (rect != null) {
        if (!rect.isEmpty) {
          path.addRect(rect.shift(shift!));
        }
        continue;
      }
      Path area = Path()..addRect(slot.region!);
      for (final _Clip clip in clips) {
        area = Path.combine(PathOperation.intersect, area, clip.asPath());
      }
      path.addPath(area.transform(where.storage), Offset.zero);
    }
    var i = 0;
    for (final MapEntry<(ui.ImageFilter, bool), Path> group
        in regions.entries) {
      final ClipRectLayer rect;
      if (i < _groups.length) {
        rect = _groups[i].layer!;
      } else {
        rect = ClipRectLayer(clipBehavior: Clip.hardEdge);
        // The path clip within its bounds' rect clip: a path clip alone
        // right around a backdrop filter moves what it reads by a pixel.
        final path = ClipPathLayer(clipBehavior: Clip.hardEdge);
        rect.append(path);
        path.append(GlassPassLayer());
        _groups.add(LayerHandle<ClipRectLayer>()..layer = rect);
      }
      if (rect.parent == null) {
        append(rect);
      }
      final path = rect.firstChild! as ClipPathLayer;
      final blur = path.firstChild! as GlassPassLayer;
      rect.clipRect = group.value.getBounds();
      path
        ..clipPath = group.value
        ..clipBehavior = group.key.$2 ? Clip.antiAlias : Clip.hardEdge;
      blur
        ..filter = group.key.$1
        ..backdropKey = keys[group.key];
      i++;
    }
    for (; i < _groups.length; i++) {
      _groups[i].layer!.remove();
    }
  }
}

// A clip layer's clip, moved into a painter's coordinates.
class _Clip {
  const _Clip(this.shape, this.behavior, this.source, this.toPainter);

  /// Its shape: a [Rect], [RRect] or [RSuperellipse] moved there, or a
  /// [Path] moved or transformed there.
  final Object shape;
  final Clip behavior;

  /// The clip layer's own shape, and the transform from its coordinates to
  /// the painter's: what [shape] was worked out from.
  final Object source;
  final Matrix4 toPainter;

  /// The clip of [layer], if it clips, with [toPainter] from the screen's
  /// physical pixels to the painter's coordinates.
  static _Clip? of(ContainerLayer layer, Matrix4 toPainter) {
    final Object? shape;
    final Clip behavior;
    if (layer is ClipRectLayer) {
      shape = layer.clipRect;
      behavior = layer.clipBehavior;
    } else if (layer is ClipRRectLayer) {
      shape = layer.clipRRect;
      behavior = layer.clipBehavior;
    } else if (layer is ClipRSuperellipseLayer) {
      shape = layer.clipRSuperellipse;
      behavior = layer.clipBehavior;
    } else if (layer is ClipPathLayer) {
      shape = layer.clipPath;
      behavior = layer.clipBehavior;
    } else {
      return null;
    }
    if (shape == null || behavior == Clip.none) {
      return null;
    }
    final Matrix4 m = toPainter.clone()..multiply(_toScreen(layer).$1);
    final Offset? shift = _asOffset(m);
    if (shift != null) {
      return _Clip(
        switch (shape) {
          final Rect r => r.shift(shift),
          final RRect r => r.shift(shift),
          final RSuperellipse r => r.shift(shift),
          final Path p => p.shift(shift),
          _ => throw StateError('$shape'),
        },
        behavior,
        shape,
        m,
      );
    }
    final Path path = switch (shape) {
      final Rect r => Path()..addRect(r),
      final RRect r => Path()..addRRect(r),
      final RSuperellipse r => Path()..addRSuperellipse(r),
      final Path p => p,
      _ => throw StateError('$shape'),
    };
    return _Clip(path.transform(m.storage), behavior, shape, m);
  }

  /// [shape] as a path.
  Path asPath() => switch (shape) {
    final Rect r => Path()..addRect(r),
    final RRect r => Path()..addRRect(r),
    final RSuperellipse r => Path()..addRSuperellipse(r),
    final Path p => p,
    _ => throw StateError('$shape'),
  };

  void push(ui.SceneBuilder builder) {
    switch (shape) {
      case final Rect r:
        builder.pushClipRect(r, clipBehavior: behavior);
      case final RRect r:
        builder.pushClipRRect(r, clipBehavior: behavior);
      case final RSuperellipse r:
        builder.pushClipRSuperellipse(r, clipBehavior: behavior);
      case final Path p:
        builder.pushClipPath(p, clipBehavior: behavior);
    }
  }

  // Whether [a] and [b] clip the same: from the same shapes (a path, the
  // same path), moved the same.
  static bool sameAll(List<_Clip> a, List<_Clip> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      final _Clip x = a[i];
      final _Clip y = b[i];
      if (x.behavior != y.behavior ||
          !(x.source is Path
              ? identical(x.source, y.source)
              : x.source == y.source) ||
          !_same(x.toPainter, y.toPainter)) {
        return false;
      }
    }
    return true;
  }
}

// From the coordinates [layer]'s children are drawn in to the screen's
// physical pixels (its root layer's), from the current offsets and
// transforms of the layers above it; and whether one of them is a
// FollowerLayer, which only knows its transform as it is composited.
(Matrix4, bool) _toScreen(ContainerLayer layer) {
  final chain = <ContainerLayer>[];
  for (ContainerLayer? l = layer; l != null; l = l.parent) {
    chain.add(l);
  }
  final Matrix4 m = Matrix4.identity();
  var belowFollower = false;
  for (var i = chain.length - 1; i >= 0; i--) {
    final ContainerLayer l = chain[i];
    if (l is TransformLayer) {
      // As it composites: its transform, moved by its offset.
      m.translateByDouble(l.offset.dx, l.offset.dy, 0, 1);
      final Matrix4? transform = l.transform;
      if (transform != null) {
        m.multiply(transform);
      }
    } else if (l is OffsetLayer) {
      m.translateByDouble(l.offset.dx, l.offset.dy, 0, 1);
    } else if (i > 0) {
      belowFollower = belowFollower || l is FollowerLayer;
      l.applyTransform(chain[i - 1], m);
    }
  }
  return (m, belowFollower);
}

// Whether two transforms place a painter the same, to well under a pixel.
bool _same(Matrix4 a, Matrix4 b) {
  final Float64List x = a.storage;
  final Float64List y = b.storage;
  for (var i = 0; i < 16; i++) {
    if ((x[i] - y[i]).abs() > 1e-4) {
      return false;
    }
  }
  return true;
}

bool _sameAll(List<Matrix4>? a, List<Matrix4> b) {
  if (a == null || a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i++) {
    if (!_same(a[i], b[i])) {
      return false;
    }
  }
  return true;
}

// [m]'s offset, if it only moves (in the plane).
Offset? _asOffset(Matrix4 m) {
  final Float64List s = m.storage;
  const identity = <double>[1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0];
  for (var i = 0; i < 12; i++) {
    if ((s[i] - identity[i]).abs() > 1e-6) {
      return null;
    }
  }
  if (s[14].abs() > 1e-6 || (s[15] - 1).abs() > 1e-6) {
    return null;
  }
  return Offset(s[12], s[13]);
}

/// A backdrop filter layer of a glass pass: its filter reads the backdrop
/// and draws in the screen's physical pixels, where its painter placed it
/// (see [ScreenAnchorLayer]).
///
/// [contentScene] leaves its filter out, and keeps what is drawn in it.
class GlassPassLayer extends BackdropFilterLayer {}

/// The pass that takes a glass's read of the screen before its shadow is
/// painted, for its glass pass to read too: it draws one pixel, as it was,
/// under the glass.
class GlassReadLayer extends GlassPassLayer {}

/// A scene of what [root] last composited within [rect] (in [root]'s
/// coordinates), at [ratio] pixels per point, without the glass passes in it:
/// the filters of its [GlassPassLayer]s, and the frosts of [ScreenSlotLayer]s.
///
/// For a snapshot of what lies behind glass. A glass pass is placed for the
/// screen's pixels, so drawn into a snapshot at another scale it misses its
/// glass and puts back what it read: [OffsetLayer.toImage] ran every pass in
/// the backdrop, each as costly as in a frame, for a picture without any
/// glass. And unlike [OffsetLayer.toImage], it leaves the layers as they
/// were composited (it gives none of them a new engine layer). Backdrop
/// filters reading the screen together (with one [BackdropKey]) still do.
///
/// Built with [builder], if given (for tests).
ui.Scene contentScene(
  OffsetLayer root,
  Rect rect,
  double ratio, {
  ui.SceneBuilder? builder,
}) {
  builder ??= ui.SceneBuilder();
  builder.pushTransform(
    (Matrix4.diagonal3Values(
      ratio,
      ratio,
      1,
    )..translateByDouble(-rect.left, -rect.top, 0, 1)).storage,
  );
  _addContentOf(builder, root, <BackdropKey, int>{});
  builder.pop();
  return builder.build();
}

void _addContentOf(
  ui.SceneBuilder builder,
  ContainerLayer layer,
  Map<BackdropKey, int> groups,
) {
  for (
    Layer? child = layer.firstChild;
    child != null;
    child = child.nextSibling
  ) {
    _addContent(builder, child, groups);
  }
}

// [layer] as it adds itself to a scene, glass passes left out; [groups],
// the ids in the scene of the backdrop filters reading the screen together.
void _addContent(
  ui.SceneBuilder builder,
  Layer layer,
  Map<BackdropKey, int> groups,
) {
  void under(Object? pushed, ContainerLayer layer) {
    _addContentOf(builder, layer, groups);
    if (pushed != null) {
      builder.pop();
    }
  }

  switch (layer) {
    case final PictureLayer l:
      final ui.Picture? picture = l.picture;
      if (picture != null) {
        builder.addPicture(
          Offset.zero,
          picture,
          isComplexHint: l.isComplexHint,
          willChangeHint: l.willChangeHint,
        );
      }
    case final TextureLayer l:
      builder.addTexture(
        l.textureId,
        offset: l.rect.topLeft,
        width: l.rect.width,
        height: l.rect.height,
        freeze: l.freeze,
        filterQuality: l.filterQuality,
      );
    case final PlatformViewLayer l:
      builder.addPlatformView(
        l.viewId,
        offset: l.rect.topLeft,
        width: l.rect.width,
        height: l.rect.height,
      );
    case ScreenSlotLayer() || HeavyBlursLayer():
      // Only frosts.
      return;
    case final GlassPassLayer l:
      _addContentOf(builder, l, groups);
    case final BackdropFilterLayer l:
      final ui.ImageFilter? filter = l.filter;
      final BackdropKey? key = l.backdropKey;
      under(
        filter == null
            ? null
            : builder.pushBackdropFilter(
                filter,
                blendMode: l.blendMode,
                backdropId: key == null ? null : groups[key] ??= groups.length,
              ),
        l,
      );
    case final TransformLayer l:
      final Matrix4? transform = l.transform;
      if (transform == null) {
        return;
      }
      under(
        builder.pushTransform(
          (Matrix4.translationValues(
            l.offset.dx,
            l.offset.dy,
            0,
          )..multiply(transform)).storage,
        ),
        l,
      );
    case final OpacityLayer l:
      final int? alpha = l.alpha;
      if (l.firstChild == null || alpha == null) {
        return;
      }
      under(
        alpha < 255
            ? builder.pushOpacity(alpha, offset: l.offset)
            : builder.pushOffset(l.offset.dx, l.offset.dy),
        l,
      );
    case final ImageFilterLayer l:
      final ui.ImageFilter? filter = l.imageFilter;
      under(
        filter == null
            ? builder.pushOffset(l.offset.dx, l.offset.dy)
            : builder.pushImageFilter(filter, offset: l.offset),
        l,
      );
    case final OffsetLayer l:
      under(builder.pushOffset(l.offset.dx, l.offset.dy), l);
    case final ClipRectLayer l:
      final Rect? clip = l.clipRect;
      under(
        clip == null
            ? null
            : builder.pushClipRect(clip, clipBehavior: l.clipBehavior),
        l,
      );
    case final ClipRRectLayer l:
      final RRect? clip = l.clipRRect;
      under(
        clip == null
            ? null
            : builder.pushClipRRect(clip, clipBehavior: l.clipBehavior),
        l,
      );
    case final ClipRSuperellipseLayer l:
      final RSuperellipse? clip = l.clipRSuperellipse;
      under(
        clip == null
            ? null
            : builder.pushClipRSuperellipse(clip, clipBehavior: l.clipBehavior),
        l,
      );
    case final ClipPathLayer l:
      final Path? clip = l.clipPath;
      under(
        clip == null
            ? null
            : builder.pushClipPath(clip, clipBehavior: l.clipBehavior),
        l,
      );
    case final ColorFilterLayer l:
      final ColorFilter? filter = l.colorFilter;
      under(filter == null ? null : builder.pushColorFilter(filter), l);
    case final ShaderMaskLayer l:
      final Shader? shader = l.shader;
      final Rect? maskRect = l.maskRect;
      final BlendMode? blendMode = l.blendMode;
      under(
        shader == null || maskRect == null || blendMode == null
            ? null
            : builder.pushShaderMask(shader, maskRect, blendMode),
        l,
      );
    case final LeaderLayer l:
      under(
        l.offset == Offset.zero
            ? null
            : builder.pushOffset(l.offset.dx, l.offset.dy),
        l,
      );
    case final FollowerLayer l:
      final Layer? first = l.firstChild;
      if (first == null ||
          (l.link.leader == null && !(l.showWhenUnlinked ?? true))) {
        return;
      }
      // Where it last put its children, as it was composited.
      final transform = Matrix4.identity();
      l.applyTransform(first, transform);
      under(builder.pushTransform(transform.storage), l);
    case final ContainerLayer l:
      _addContentOf(builder, l, groups);
    default:
      // A performance overlay, or a layer drawing nothing of the backdrop.
      return;
  }
}

/// What [contentScene] would draw of [root]: values equal for the same
/// drawing (the layers it draws, by identity, and how they place, clip and
/// fade what they hold), so that a snapshot of it can be kept until they
/// change. A texture or a platform view, which change without their layers,
/// never compares equal.
List<Object?> contentFingerprint(OffsetLayer root) {
  final values = <Object?>[];
  _fingerprintOf(values, root);
  return values;
}

// Ends a layer's children in a fingerprint.
const Object _end = Object();

void _fingerprintOf(List<Object?> values, ContainerLayer layer) {
  for (
    Layer? child = layer.firstChild;
    child != null;
    child = child.nextSibling
  ) {
    _fingerprint(values, child);
  }
  values.add(_end);
}

void _fingerprint(List<Object?> values, Layer layer) {
  switch (layer) {
    case final PictureLayer l:
      values.add(l.picture);
      return;
    case TextureLayer() || PlatformViewLayer():
      values.add(Object());
      return;
    case ScreenSlotLayer() || HeavyBlursLayer():
      return;
    case final GlassPassLayer l:
      values.add(l);
    case final BackdropFilterLayer l:
      values.addAll(<Object?>[l, l.filter, l.blendMode, l.backdropKey]);
    case final TransformLayer l:
      // A copy: a matrix changed in place must not change the print kept.
      final Matrix4? transform = l.transform;
      values.addAll(<Object?>[
        l,
        transform == null ? null : Matrix4.copy(transform),
        l.offset,
      ]);
    case final OpacityLayer l:
      values.addAll(<Object?>[l, l.alpha, l.offset]);
    case final ImageFilterLayer l:
      values.addAll(<Object?>[l, l.imageFilter, l.offset]);
    case final OffsetLayer l:
      values.addAll(<Object?>[l, l.offset]);
    case final ClipRectLayer l:
      values.addAll(<Object?>[l, l.clipRect, l.clipBehavior]);
    case final ClipRRectLayer l:
      values.addAll(<Object?>[l, l.clipRRect, l.clipBehavior]);
    case final ClipRSuperellipseLayer l:
      values.addAll(<Object?>[l, l.clipRSuperellipse, l.clipBehavior]);
    case final ClipPathLayer l:
      values.addAll(<Object?>[l, l.clipPath, l.clipBehavior]);
    case final ColorFilterLayer l:
      values.addAll(<Object?>[l, l.colorFilter]);
    case final ShaderMaskLayer l:
      values.addAll(<Object?>[l, l.shader, l.maskRect, l.blendMode]);
    case final LeaderLayer l:
      values.addAll(<Object?>[l, l.offset]);
    case final FollowerLayer l:
      final Layer? first = l.firstChild;
      final transform = Matrix4.identity();
      if (first != null) {
        l.applyTransform(first, transform);
      }
      values.addAll(<Object?>[
        l,
        transform,
        l.link.leader == null,
        l.showWhenUnlinked,
      ]);
    case final ContainerLayer l:
      values.add(l);
    default:
      values.add(layer);
      return;
  }
  _fingerprintOf(values, layer as ContainerLayer);
}

/// Whether [a] is composited before [b], both in one layer tree and neither
/// holding the other.
bool drawnBefore(Layer a, Layer b) {
  final up = <Layer>[];
  for (Layer? l = a; l != null; l = l.parent) {
    up.add(l);
  }
  final Set<Layer> ancestors = up.toSet();
  if (ancestors.contains(b)) {
    return false;
  }
  Layer below = b;
  for (ContainerLayer? l = b.parent; l != null; below = l, l = l.parent) {
    final int at = up.indexOf(l);
    if (at < 0) {
      continue;
    }
    if (at == 0) {
      return false;
    }
    final Layer aBelow = up[at - 1];
    for (Layer? c = l.firstChild; c != null; c = c.nextSibling) {
      if (identical(c, aBelow)) {
        return true;
      }
      if (identical(c, below)) {
        return false;
      }
    }
    return false;
  }
  return false;
}

/// Whether [a] is under a clip [b] is not under: drawn there, it would be
/// cut where [b]'s painter isn't.
bool clippedApart(Layer a, Layer b) {
  final over = <Layer>{};
  for (Layer? l = b.parent; l != null; l = l.parent) {
    over.add(l);
  }
  for (ContainerLayer? l = a.parent; l != null; l = l.parent) {
    if (over.contains(l)) {
      return false;
    }
    if (l is ClipRectLayer ||
        l is ClipRRectLayer ||
        l is ClipRSuperellipseLayer ||
        l is ClipPathLayer) {
      return true;
    }
  }
  return false;
}
