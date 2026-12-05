shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A flat sheet of mist: drifting noise, soft toward the card's edge. Cards lie
// low over the street under lamps and over the canal, so light seems to hang
// in the air without volumetric fog.

#include "res://assets/materials/shaders/noise.gdshaderinc"

global uniform float wg_motion;

uniform vec4 color : source_color = vec4(0.56, 0.91, 1.0, 1.0);
uniform float density : hint_range(0.0, 1.0) = 0.2;
uniform float scale = 0.17;
uniform vec2 drift = vec2(0.035, 0.02);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz * scale + drift * TIME * wg_motion;
	float n = fbm2(p);
	float edge = 1.0 - smoothstep(0.3, 1.0, length(UV * 2.0 - 1.0));
	ALBEDO = color.rgb;
	ALPHA = density * edge * smoothstep(0.2, 0.75, n);
}
