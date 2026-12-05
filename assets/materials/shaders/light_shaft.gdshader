shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A cone of lit air under a lamp (the "cards" light shafts): bright at the
// lamp, gone at the street, soft at the silhouette, with slow dust. Mixed, not
// added: over a surface that is already bright it adds nothing, so it can
// never push a lit wall over the glow threshold.

#include "res://assets/materials/shaders/noise.gdshaderinc"

global uniform float wg_motion;

uniform vec4 color : source_color = vec4(0.56, 0.91, 1.0, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.3;
uniform float height = 3.4;  // the cone mesh is centred on its origin

varying vec3 wpos;
varying float h;

void vertex() {
	h = clamp(VERTEX.y / height + 0.5, 0.0, 1.0);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float rim = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float fall = smoothstep(0.0, 0.18, h) * mix(0.3, 1.0, h * h);
	float dust = 0.72 + 0.28 * vnoise(vec2((wpos.x + wpos.z) * 2.2, wpos.y * 1.6 + TIME * 0.22 * wg_motion));
	ALBEDO = color.rgb;
	ALPHA = strength * rim * fall * dust;
}
