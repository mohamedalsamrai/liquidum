import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/src/shader_program.dart';
import 'package:liquidum/src/uniforms.dart';

void main() {
  testWidgets("uniforms set through their place are where the shader's own "
      'slots put them, an array\'s elements four floats apart', (
    WidgetTester tester,
  ) async {
    for (final String name in <String>['glass.frag', 'lens.frag']) {
      await tester.runAsync(() => ShaderProgram(name).load());
    }
    void expectPlaces(
      String program,
      List<String> vec4s,
      Map<String, int> arrays,
    ) {
      final ui.FragmentProgram p = ShaderProgram(program).program!;
      final ui.FragmentShader shader = p.fragmentShader();
      addTearDown(shader.dispose);
      final UniformLayout layout = UniformLayout.of(p);
      for (final name in vec4s) {
        expect(
          layout.vec4(shader, name).at,
          shader.getUniformFloat(name).shaderIndex,
          reason: '$program $name',
        );
      }
      for (final MapEntry<String, int> array in arrays.entries) {
        final Vec4Uniforms elements = layout.vec4s(shader, array.key);
        for (var i = 0; i < array.value; i++) {
          expect(
            elements[i].at,
            shader.getUniformFloat(array.key, 4 * i).shaderIndex,
            reason: '$program ${array.key}[$i]',
          );
        }
      }
    }

    expectPlaces(
      'glass.frag',
      <String>['uPass', 'uOptics', 'uRim', 'uShadow', 'uFrost', 'uArrow'],
      <String, int>{
        'uShapes': 8,
        'uShapeInfo': 8,
        'uShapeTints': 16,
        'uBleed': 4,
        'uShapeMaterials': 8,
        'uLabelBoxes': 8,
        'uLabelMasks': 8,
        'uLabelColors': 8,
      },
    );
    expectPlaces(
      'lens.frag',
      <String>['uPass', 'uLens', 'uOptics', 'uShow', 'uRimShade'],
      <String, int>{'uTints': 10},
    );
  });
}
