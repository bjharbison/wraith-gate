shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
// The city below the city. One big plane under the region; each fragment walks
// down the view ray through up to four procedural layers of rooftops, so the
// lower streets show through the gaps of the upper ones. Deeper is darker and
// closer to the fog colour. Costs one draw call and no textures.

#include "res://assets/materials/shaders/noise.gdshaderinc"

uniform int layers : hint_range(1, 4) = 2;
uniform vec3 fog_color : source_color = vec3(0.055, 0.094, 0.19);
uniform vec3 roof_color : source_color = vec3(0.15, 0.14, 0.22);
uniform vec3 light_a : source_color = vec3(0.24, 0.91, 1.0);
uniform vec3 light_b : source_color = vec3(1.0, 0.31, 0.85);
uniform vec3 light_c : source_color = vec3(1.0, 0.83, 0.36);
uniform float block = 9.0;  // tiles per block on the first layer
uniform float first_depth = 7.0;
uniform float layer_gap = 8.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 pick_light(float k) {
	return k < 0.4 ? light_a : (k < 0.75 ? light_b : light_c);
}

void fragment() {
	// The camera is orthographic: every fragment shares one view direction.
	vec3 ray = normalize((INV_VIEW_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
	vec2 slope = ray.xz / max(-ray.y, 0.2);
	vec3 col = fog_color * 0.45;
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		if (i >= layers) {
			break;
		}
		float fi = float(i);
		float depth = first_depth + layer_gap * fi;
		float bs = block * (1.0 + 0.3 * fi);
		vec2 p = (wpos.xz + slope * depth) / bs + vec2(fi * 3.7, fi * 5.3);
		vec2 cell = floor(p);
		vec2 f = fract(p);
		vec2 hh = hash22(cell + fi * 17.0);
		float street = 0.1 + 0.07 * hh.x;
		float vis = exp(-depth * 0.065);
		bool inside = f.x > street && f.x < 1.0 - street && f.y > street && f.y < 1.0 - street;
		if (inside && hh.y > 0.16) {
			vec3 c = roof_color * (0.55 + 0.6 * hh.x);
			// Parapet: a lighter rim just inside the roof edge.
			float rim_d = min(min(f.x - street, 1.0 - street - f.x), min(f.y - street, 1.0 - street - f.y));
			c *= 1.0 + 0.5 * (1.0 - smoothstep(0.0, 0.03, rim_d));
			// Skylights and roof signs on a 5x5 grid.
			vec2 gp = f * 5.0;
			vec2 gid = floor(gp);
			vec2 gf = fract(gp);
			float k = hash21(cell * 7.0 + gid + fi * 3.0);
			float lit = step(0.91, k) * step(0.2, gf.x) * step(gf.x, 0.8) * step(0.32, gf.y) * step(gf.y, 0.68);
			c += pick_light(fract(k * 37.0)) * lit * 0.9;
			col = mix(fog_color, c, vis) + glow;
			glow = vec3(0.0);
			break;
		}
		// A street canyon: its lights bleed up through the gap.
		float lane = 1.0 - smoothstep(0.0, street, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
		glow += pick_light(hash21(cell + fi * 5.0)) * 0.05 * vis * (0.4 + 0.6 * lane);
	}
	ALBEDO = col + glow;
}
