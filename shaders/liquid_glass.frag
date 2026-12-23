#version 460 core

#include <flutter/runtime_effect.glsl>

precision mediump float;

// Liquid Glass ve stylu Apple: lom svetla na okraji (sklo jako cocka),
// barevny lem, svetly odlesk po obvodu, ktery se nataci podle naklonu telefonu.
//
// Poradi uniformu musi odpovidat setFloat v glass.dart.
uniform vec2 uSize;      // 0,1  velikost plochy (logicke px)
uniform vec2 uOrigin;    // 2,3  levy horni roh plochy vuci pozadi
uniform vec2 uScreen;    // 4,5  velikost obrazku pozadi
uniform float uRadius;   // 6    polomer rohu
uniform vec2 uTilt;      // 7,8  naklon telefonu -1..1
uniform vec4 uTint;      // 9-12 barva a sila zabarveni skla
uniform float uBend;     // 13   sila lomu na okraji (px)
uniform sampler2D uBg;   // obrazek pozadi (rozmazany obal stanice)

out vec4 fragColor;

vec3 backdrop(vec2 pos) {
  vec2 uv = clamp(pos / uScreen, vec2(0.002), vec2(0.998));
  return texture(uBg, uv).rgb;
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 c = uSize * 0.5;
  vec2 p = pos - c;
  float r = min(uRadius, min(c.x, c.y));

  // Vzdalenost od okraje zaobleneho obdelniku (uvnitr zaporna).
  vec2 q = abs(p) - (c - vec2(r));
  float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;

  float coverage = clamp(0.5 - d, 0.0, 1.0);
  // Zadny predcasny "return": s nim shader na Windows nekdy nejde prelozit.
  // Mimo plochu vyjde coverage 0, tedy pruhledno.

  // Normala okraje (smer ven).
  vec2 nrm;
  if (q.x > 0.0 && q.y > 0.0) {
    nrm = normalize(q);
  } else if (q.x > q.y) {
    nrm = vec2(1.0, 0.0);
  } else {
    nrm = vec2(0.0, 1.0);
  }
  nrm *= sign(p + vec2(0.0001));

  // 0 na okraji, 1 hloubeji nez "band" px od okraje.
  float band = min(24.0, r + 8.0);
  float inner = clamp(-d / band, 0.0, 1.0);
  float lens = (1.0 - inner) * (1.0 - inner);

  // Lom: u okraje sklo "vtahuje" obraz zevnitr, jako vypoukla cocka.
  vec2 g = uOrigin + pos - nrm * lens * uBend;
  float ca = lens * 2.4;
  vec3 col;
  col.r = backdrop(g - nrm * ca).r;
  col.g = backdrop(g).g;
  col.b = backdrop(g + nrm * ca).b;

  // Telo skla: o kousek svetlejsi a sytejsi nez pozadi, lehce zabarvene.
  float luma = dot(col, vec3(0.299, 0.587, 0.114));
  col = mix(vec3(luma), col, 1.22);
  col = col * 1.05 + vec3(0.035);
  col = mix(col, uTint.rgb, uTint.a);

  // Odlesk po obvodu: svetlo se natoci podle naklonu telefonu.
  vec2 light = normalize(vec2(-0.55, -0.85) + uTilt * vec2(0.95, 0.75));
  float rimLine = 1.0 - smoothstep(0.0, 2.2, abs(d + 1.1));
  float facing = pow(max(dot(nrm, light), 0.0), 2.0);
  float opposite = pow(max(dot(nrm, -light), 0.0), 2.0);
  col += vec3(rimLine * (0.16 + 0.82 * facing + 0.32 * opposite));

  // Mekka zare uvnitr u osvetlene hrany a jemny lesk nahore.
  col += vec3(lens * facing * 0.10);
  col += vec3((1.0 - smoothstep(0.0, uSize.y * 0.55, pos.y)) * 0.035);

  col = clamp(col, 0.0, 1.0);
  fragColor = vec4(col * coverage, coverage);
}
