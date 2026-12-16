import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// The rect, in global coordinates, of the first widget in the tree that
/// [test] accepts.
Rect? rectOf(bool Function(Widget widget) test) {
  Rect? found;
  void visit(Element e) {
    if (found != null) return;
    if (test(e.widget)) {
      final RenderObject? ro = e.renderObject;
      if (ro is RenderBox && ro.hasSize && ro.attached) {
        found = ro.localToGlobal(Offset.zero) & ro.size;
        return;
      }
    }
    e.visitChildElements(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildElements(visit);
  return found;
}

/// A synthetic finger: real pointer events through the gesture binding, so
/// widgets react exactly as to a touch.
class Finger {
  Finger() {
    _all.add(this);
  }

  static final Set<Finger> _all = <Finger>{};

  /// While false, fingers stay up: set by the harness before it tears a
  /// scenario down, so no pointer is left on a widget being removed.
  static bool enabled = true;

  /// Lifts every finger and keeps them up until [enabled] is set again.
  static void liftAll() {
    enabled = false;
    for (final Finger f in _all.toList()) {
      f.up();
    }
    _all.clear();
  }

  static int _nextPointer = 900;
  final Stopwatch _clock = Stopwatch()..start();
  int? _pointer;
  Offset _at = Offset.zero;

  bool get isDown => _pointer != null;

  Duration get _now => _clock.elapsed;

  void down(Offset at) {
    if (!enabled) return;
    if (_pointer != null) up();
    _pointer = _nextPointer++;
    _at = at;
    GestureBinding.instance.handlePointerEvent(
      PointerDownEvent(pointer: _pointer!, position: at, timeStamp: _now),
    );
  }

  void moveTo(Offset at) {
    if (_pointer == null || !enabled) return;
    final Offset delta = at - _at;
    _at = at;
    GestureBinding.instance.handlePointerEvent(
      PointerMoveEvent(
        pointer: _pointer!,
        position: at,
        delta: delta,
        timeStamp: _now,
      ),
    );
  }

  void up() {
    if (_pointer == null) return;
    GestureBinding.instance.handlePointerEvent(
      PointerUpEvent(pointer: _pointer!, position: _at, timeStamp: _now),
    );
    _pointer = null;
  }
}
