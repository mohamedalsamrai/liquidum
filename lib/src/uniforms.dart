import 'dart:ui' as ui;

/// Where each float uniform of a fragment program starts, looked up once
/// for the program, by name.
///
/// A shader's uniform slots ([ui.FragmentShader.getUniformVec4] and the
/// like) are an object for each float, each with a weak reference the
/// shader keeps; each new one goes through all of those it has so far.
/// Glass with arrays of shapes, tints and labels made hundreds of them for
/// each of its shaders: glass painted for the first time took milliseconds
/// for that alone (a screen's first frame, #29). Uniforms set through their
/// place ([Vec4Uniform]) make none.
class UniformLayout {
  UniformLayout._();

  static final Expando<UniformLayout> _of = Expando<UniformLayout>();

  /// The layout of [program].
  static UniformLayout of(ui.FragmentProgram program) =>
      _of[program] ??= UniformLayout._();

  final Map<String, int> _at = <String, int>{};

  // Where [name] starts, learned from [shader] the first time.
  int _start(ui.FragmentShader shader, String name) =>
      _at[name] ??= shader.getUniformFloat(name).shaderIndex;

  /// A vec4 uniform of [shader] (one of the program's) named [name].
  Vec4Uniform vec4(ui.FragmentShader shader, String name) =>
      Vec4Uniform(shader, _start(shader, name));

  /// A vec4 array uniform of [shader] (one of the program's) named [name].
  Vec4Uniforms vec4s(ui.FragmentShader shader, String name) =>
      Vec4Uniforms(shader, _start(shader, name));
}

/// A vec4 uniform of [shader], its floats from [at] on.
class Vec4Uniform {
  /// The vec4 at [at].
  const Vec4Uniform(this.shader, this.at);

  /// The shader it is a uniform of.
  final ui.FragmentShader shader;

  /// The index of its first float.
  final int at;

  /// Sets it to (x, y, z, w).
  void set(double x, double y, double z, double w) {
    shader
      ..setFloat(at, x)
      ..setFloat(at + 1, y)
      ..setFloat(at + 2, z)
      ..setFloat(at + 3, w);
  }
}

/// A vec4 array uniform of [shader], its floats from [at] on.
class Vec4Uniforms {
  /// The array whose first float is at [at].
  const Vec4Uniforms(this.shader, this.at);

  /// The shader it is a uniform of.
  final ui.FragmentShader shader;

  /// The index of its first float.
  final int at;

  /// Its element [i].
  Vec4Uniform operator [](int i) => Vec4Uniform(shader, at + 4 * i);
}
