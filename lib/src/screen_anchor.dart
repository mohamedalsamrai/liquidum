import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

/// Holds a painter's shader passes, and places them again wherever its
/// layer is composited.
///
/// A backdrop filter's shader reads and draws in the screen's pixels, not in
/// its layer's coordinates, so glass gives its passes where it is on screen
/// as it paints. A layer can move without its painter painting again,
/// though: a list's items as it scrolls and a page as it slides in are moved
/// behind their repaint boundaries, their layers kept. Passes placed only as
/// they painted would go on drawing where they were. Each frame this layer
/// is composited, it has [onPlace] place them again if the painter has moved
/// on screen since they were placed, before they are drawn.
class ScreenAnchorLayer extends ContainerLayer {
  /// Places the passes for `toScreen`, from the painter's coordinates to the
  /// screen's physical pixels: sets their shaders' uniforms, and their
  /// layers' filters again (a shader filter copies its shader's uniforms).
  void Function(Matrix4 toScreen)? onPlace;

  /// Where the painter's coordinates start in this layer's: the offset it
  /// was painted at.
  Offset origin = Offset.zero;

  // What the passes were last placed for.
  Matrix4? _placed;

  /// Notes that the painter placed its passes for [toScreen] as it painted.
  void placedFor(Matrix4 toScreen) {
    _placed = toScreen;
  }

  /// The painter's coordinates to the screen's physical pixels, from where
  /// this layer is in the layer tree now.
  Matrix4 get toScreen =>
      layerToScreen(this)..translateByDouble(origin.dx, origin.dy, 0, 1);

  /// Places the passes again if the painter has moved on screen since they
  /// were last placed.
  void follow() {
    final Matrix4 now = toScreen;
    final Matrix4? placed = _placed;
    if (placed != null && _same(placed, now)) {
      return;
    }
    _placed = now;
    onPlace?.call(now);
  }

  // Composited every frame, whether or not its painter painted: it moves
  // with layers above it that it is not told about.
  @override
  bool get alwaysNeedsAddToScene => true;

  @override
  void addToScene(ui.SceneBuilder builder) {
    follow();
    // Draws what placing the passes changed in this frame: the layers
    // between this one and the filters placing set again (their clips),
    // unchanged themselves, would otherwise be kept as last drawn, filters
    // and all, and the passes drawn a frame late.
    updateSubtreeNeedsAddToScene();
    super.addToScene(builder);
  }
}

/// Draws passes of [anchor]'s painter that lie elsewhere in the layer tree
/// (a glass's frost, drawn by the backdrop under it) where that painter is
/// when the frame is composited, as [ScreenAnchorLayer] does its own.
///
/// Moved by an offset alone where it can be: a transform layer there would
/// keep the engine from sharing the backdrop's reads. While [anchor] is not
/// in the layer tree (its painter is not drawn), it draws nothing.
class ScreenSlotLayer extends ContainerLayer {
  /// The layer of the painter whose passes these are.
  ScreenAnchorLayer? anchor;

  // From the painter's coordinates to this layer's parent's, as last drawn.
  Matrix4 _toParent = Matrix4.identity();

  // Composited every frame, as its anchor is.
  @override
  bool get alwaysNeedsAddToScene => true;

  @override
  void addToScene(ui.SceneBuilder builder) {
    final ScreenAnchorLayer? anchor = this.anchor;
    final ContainerLayer? parent = this.parent;
    if (anchor == null || !anchor.attached || parent == null) {
      return;
    }
    // This frame's place, though the painter's own layers are composited
    // after this one, drawn this frame (see ScreenAnchorLayer.addToScene).
    anchor.follow();
    updateSubtreeNeedsAddToScene();
    final Matrix4? fromScreen = Matrix4.tryInvert(layerToScreen(parent));
    if (fromScreen == null) {
      return;
    }
    _toParent = fromScreen..multiply(anchor.toScreen);
    final Offset? shift = _asOffset(_toParent);
    final ui.EngineLayer? old = engineLayer;
    if (shift != null) {
      engineLayer = builder.pushOffset(
        shift.dx,
        shift.dy,
        oldLayer: old is ui.OffsetEngineLayer ? old : null,
      );
    } else {
      engineLayer = builder.pushTransform(
        _toParent.storage,
        oldLayer: old is ui.TransformEngineLayer ? old : null,
      );
    }
    addChildrenToScene(builder);
    builder.pop();
  }

  @override
  void applyTransform(Layer? child, Matrix4 transform) {
    transform.multiply(_toParent);
  }
}

/// From the coordinates [layer]'s children are drawn in to the screen's
/// physical pixels (its root layer's parent's), from the current offsets and
/// transforms of the layers above it.
Matrix4 layerToScreen(ContainerLayer layer) {
  final chain = <ContainerLayer>[];
  for (ContainerLayer? l = layer; l != null; l = l.parent) {
    chain.add(l);
  }
  final Matrix4 m = Matrix4.identity();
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
      l.applyTransform(chain[i - 1], m);
    }
  }
  return m;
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
