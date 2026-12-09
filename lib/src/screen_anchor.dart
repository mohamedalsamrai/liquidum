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

  // Called on every layer before each frame is composited, kept or not.
  @override
  void updateSubtreeNeedsAddToScene() {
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
