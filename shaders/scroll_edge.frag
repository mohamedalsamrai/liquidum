#version 460 core

// UIKit's scroll-edge effect (iOS 26's soft edge, UIKit.ScrollEdgeEffectView)
// over the content under a bar.
//
// Its mask is a soft step at the edge line: m = Phi(d / 18pt), d the
// distance past the line into the bar (a black shadow of radius 18 in
// UIKit). Under it, three things, each through the mask:
// - a variable blur (UIKit's variableBlur, its mask remapped to
//   1.25 m - 0.25): a Gaussian of up to 1.72pt, in full where the mask is
//   (fitted on 8pt stripes at rest);
// - with the system light, over darker content, black at 0.25;
// - otherwise a wash toward the page's background: 0.8 with the system
//   light, and with it dark 0.85, 0.6 or 0.3 as the content is darker or
//   lighter.

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;     // capture size in pixels (set by the engine)
uniform vec4 uEdge;     // edge line y (capture px), direction (+1: the bar is above), mask sigma (px), blur sigma (px)
uniform vec4 uAmount;   // blur weight, black, wash, pass (1: the blur across; 0: the blur down, then the black and the wash)
uniform vec4 uWash;     // the wash's color (rgb)

uniform sampler2D uCapture;

out vec4 fragColor;

// The standard normal's distribution function (a tanh fit, within 0.001).
float phi(float z) {
  return 0.5 * (1.0 + tanh(0.7978846 * (z + 0.044715 * z * z * z)));
}

vec3 at(vec2 p) {
  vec2 uv = p / uSize;
  return texture(uCapture, uv).rgb;
}

// The Gaussian, in two passes: across, then down (where the black and the
// wash follow). Each samples every quarter sigma out to two sigmas, close
// enough that sharp content (text) blurs smoothly rather than repeating on
// a grid of samples, as it did sampled a sigma apart.
void main() {
  vec2 p = FlutterFragCoord().xy;
  float m = phi(uEdge.y * (uEdge.x - p.y) / uEdge.z);
  vec3 c = at(p);
  float w = uAmount.x * clamp(1.25 * m - 0.25, 0.0, 1.0);
  float sigma = uEdge.w * w;
  bool across = uAmount.w > 0.5;
  if (sigma > 0.25) {
    vec2 step = (across ? vec2(1.0, 0.0) : vec2(0.0, 1.0)) * sigma;
    vec3 sum = vec3(0.0);
    float total = 0.0;
    for (int i = -8; i <= 8; i++) {
      float t = float(i) * 0.25;
      float k = exp(-0.5 * t * t);
      sum += k * at(p + step * t);
      total += k;
    }
    c = sum / total;
  }
  if (!across) {
    c *= 1.0 - uAmount.y * m;
    c = mix(c, uWash.rgb, uAmount.z * m);
  }
  fragColor = vec4(c, 1.0);
}
