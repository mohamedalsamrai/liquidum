import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// One of this package's shaders, loaded once and shared.
class ShaderProgram {
  /// The shader [name], one for each name.
  factory ShaderProgram(String name) => _byName[name] ??= ShaderProgram._(name);

  ShaderProgram._(this.name);

  static final Map<String, ShaderProgram> _byName = <String, ShaderProgram>{};

  /// File name under `shaders/`, like `field.frag`.
  final String name;

  /// Whether shader image filters can be drawn: on Impeller, or where a
  /// test stands in for them with [debugFilter].
  static bool get filtersSupported =>
      debugFilter != null || ui.ImageFilter.isShaderFilterSupported;

  /// An image filter of [shader], as of its uniforms now.
  static ui.ImageFilter filter(ui.FragmentShader shader) =>
      debugFilter?.call(shader) ?? ui.ImageFilter.shader(shader);

  /// Stands in for `ImageFilter.shader` where it isn't supported, as under
  /// `flutter test`, so that the shader passes take the path they take on
  /// Impeller.
  @visibleForTesting
  static ui.ImageFilter Function(ui.FragmentShader shader)? debugFilter;

  /// Every shader of this package, as its pubspec lists them.
  @visibleForTesting
  static const List<String> names = <String>[
    'glass.frag',
    'field.frag',
    'backdrop.frag',
    'vibrant.frag',
    'lens.frag',
    'scroll_edge.frag',
    'popover_shadow.frag',
  ];
  static bool _loadingAll = false;

  ui.FragmentProgram? _program;
  Future<void>? _loading;

  /// The program, once [load] has finished.
  ui.FragmentProgram? get program => _program;

  /// Loads the shader. The first time, every shader of this package (see
  /// [names]) loads with it.
  ///
  /// Impeller compiles a shader as it loads it, and the frame waits. Loaded
  /// together, the shaders compile with the app's first glass, rather than
  /// in the frame where a gesture or a page first shows each one: the scroll
  /// edge as a list first scrolls under a bar, the first popover's shadow.
  Future<void> load() {
    if (!_loadingAll) {
      _loadingAll = true;
      for (final String name in names) {
        ShaderProgram(name).load();
      }
    }
    return _loading ??= _load();
  }

  Future<void> _load() async {
    // The first key is how apps see the asset; the second is how this
    // package sees it when it is the app, as in its own tests.
    final keys = <String>['packages/liquidum/shaders/$name', 'shaders/$name'];
    Object? error;
    StackTrace? stack;
    for (final key in keys) {
      try {
        _program = await ui.FragmentProgram.fromAsset(key);
        return;
      } catch (e, s) {
        error ??= e;
        stack ??= s;
      }
    }
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error!,
        stack: stack,
        library: 'liquidum',
        context: ErrorDescription('while loading the shader $name'),
      ),
    );
  }
}
