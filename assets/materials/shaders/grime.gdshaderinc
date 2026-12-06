// Body of the building shader. grime.gdshader is opaque; grime_fade.gdshader
// defines FADE and writes ALPHA (the camera's occlusion fade). Keeps the kit
// atlas as albedo times a tint, then adds dirt in world space (triplanar, so
// scaled and stretched kit pieces all get the same grain): soot that pools
// toward the street, streaks down the walls and stains on roofs.
//
// M1-16 adds surface detail, still without textures: a wall pattern in world
// space (brick, panel, plaster, corrugated sheet, glass grid), gravel and tar
// seams on roofs, and lit windows. Kit windows are found by their atlas colour
// (the city kit's blue-grey glass) and lit in soft patches, so a stretched
// piece still lights whole panes; code-built walls draw a window grid instead.

#include "res://assets/materials/shaders/noise.gdshaderinc"

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float rough : hint_range(0.0, 1.0) = 0.75;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform vec3 grime_color : source_color = vec3(0.025, 0.028, 0.045);
uniform float grime_amount : hint_range(0.0, 1.0) = 0.55;
uniform float grime_height = 2.6;  // world units over which street dirt fades out
uniform float streak_amount : hint_range(0.0, 1.0) = 0.35;
uniform float wet_base : hint_range(0.0, 1.0) = 0.4;  // how much the bottom of a wall glistens
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;
uniform int pattern = 0;  // 0 none, 1 brick, 2 panel, 3 plaster, 4 corrugated, 5 glass grid
uniform float pattern_strength : hint_range(0.0, 1.0) = 0.0;
uniform float roof_detail : hint_range(0.0, 1.0) = 0.0;
uniform int window_mode = 0;  // 0 none, 1 kit glass (by atlas colour) and drawn side windows, 2 drawn grid
uniform float window_glow = 0.0;  // emission of a lit window
uniform float window_lit : hint_range(0.0, 1.0) = 0.4;  // share of windows lit
uniform vec3 window_warm : source_color = vec3(1.0, 0.76, 0.48);
uniform vec3 window_cool : source_color = vec3(0.62, 0.9, 1.0);
uniform vec2 window_size = vec2(1.2, 1.15);  // drawn window cell, world units

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Distance (world units) from p to the nearest edge of its cell.
float cell_edge(vec2 p, vec2 size) {
	vec2 f = fract(p / size);
	vec2 e = min(f, 1.0 - f) * size;
	return min(e.x, e.y);
}

// Albedo multiplier for a wall point. wc = (along the wall, height).
float wall_pattern(vec2 wc) {
	if (pattern == 1) {  // brick: half-offset courses, a tone per brick
		vec2 size = vec2(0.5, 0.22);
		vec2 b = wc / size;
		b.x += 0.5 * mod(floor(b.y), 2.0);
		vec2 f = fract(b);
		vec2 e = min(f, 1.0 - f) * size;
		float mortar = smoothstep(0.0, 0.025, min(e.x, e.y));
		return mix(0.62, 0.86 + 0.28 * hash21(floor(b)), mortar);
	}
	if (pattern == 2) {  // panel: large sheets with seams
		vec2 size = vec2(1.6, 1.1);
		float seam = smoothstep(0.0, 0.03, cell_edge(wc, size));
		return mix(0.6, 0.9 + 0.2 * hash21(floor(wc / size)), seam);
	}
	if (pattern == 3) {  // plaster: blotches, grain and the odd crack
		float blot = fbm2(wc * 0.8 + vec2(3.7, 9.1));
		float crack = smoothstep(0.035, 0.0, abs(vnoise(wc * vec2(0.7, 2.4)) - 0.5));
		return (0.84 + 0.3 * blot) * (0.94 + 0.12 * vnoise(wc * 14.0)) * (1.0 - 0.3 * crack);
	}
	if (pattern == 4) {  // corrugated sheet: vertical ribs, a seam every 2.4
		float rib = 0.5 + 0.5 * sin(wc.x * 34.9);
		float seam = smoothstep(0.0, 0.03, cell_edge(wc, vec2(2.4, 2.6)));
		return mix(0.6, 0.8 + 0.3 * rib, seam);
	}
	if (pattern == 5) {  // glass grid: mullions between panes
		float seam = smoothstep(0.0, 0.035, cell_edge(wc, window_size));
		return mix(0.5, 0.92 + 0.16 * hash21(floor(wc / window_size)), seam);
	}
	return 1.0;
}

void fragment() {
	vec3 raw = texture(albedo_tex, UV).rgb;
	vec3 col = raw * tint.rgb;
	vec3 an = abs(wnrm);
	an /= (an.x + an.y + an.z + 0.0001);
	vec2 wc = an.x > an.z ? wpos.zy : wpos.xy;
	float on_wall = step(an.y, 0.5);
	// Kit glass: the city kit's panes are blue-grey in the atlas (linear values).
	// The kit models have windows on their front (south) only; their side walls
	// are blank, so mode 1 draws a window grid there, as mode 2 does everywhere.
	float glass = 0.0;
	float pane = 1.0;  // brightness inside a drawn pane: a centre bar, a blind, a tone per window
	bool drawn = window_mode == 2 || (window_mode == 1 && an.x > an.z);
	if (drawn) {
		vec2 f = fract(wc / window_size);
		glass = step(0.2, f.x) * step(f.x, 0.8) * step(0.26, f.y) * step(f.y, 0.8) * on_wall;
		vec2 cell = floor(wc / window_size);
		vec2 pp = (f - vec2(0.2, 0.26)) / vec2(0.6, 0.54);
		float bar = step(0.035, abs(pp.x - 0.5));
		float blind = mix(0.4, 1.0, step(pp.y, 1.0 - 0.6 * hash21(cell + vec2(3.1, 0.7))));
		pane = bar * blind * (0.45 + 0.55 * hash21(cell + vec2(9.0, 4.0)));
	} else if (window_mode == 1) {
		glass = step(0.1, raw.b - raw.r) * step(raw.b - raw.r, 0.3) * step(raw.g - 0.01, raw.b) * step(raw.b, 0.42) * on_wall * step(0.5, wnrm.z);
	}
	col *= mix(1.0, wall_pattern(wc), pattern_strength * on_wall * (1.0 - glass));
	if (roof_detail > 0.0) {
		float gravel = vnoise(wpos.xz * 11.0);
		float seam = smoothstep(0.0, 0.04, cell_edge(wpos.xz + vec2(0.3, 0.7), vec2(1.7, 40.0)));
		float patch = smoothstep(0.55, 0.7, fbm2(wpos.xz * 0.45 + vec2(21.0, 4.0)));
		float r = (0.8 + 0.35 * gravel) * mix(0.65, 1.0, seam) * (1.0 - 0.25 * patch);
		col *= mix(1.0, r, roof_detail * step(0.8, an.y));
	}
	float n = fbm2(wpos.zy * 0.9) * an.x + fbm2(wpos.xz * 0.9) * an.y + fbm2(wpos.xy * 0.9) * an.z;
	float wall = an.x + an.z;
	float sn = vnoise(vec2(wpos.z * 3.1, wpos.y * 0.22)) * an.x + vnoise(vec2(wpos.x * 3.1, wpos.y * 0.22)) * an.z;
	float streak = smoothstep(0.55, 0.9, sn / max(wall, 0.001));
	float low = 1.0 - smoothstep(0.0, grime_height, wpos.y);
	float g = grime_amount * (0.3 * n + low * 0.65 * (0.45 + n));
	g += streak_amount * wall * streak * (0.35 + 0.65 * n);
	g += an.y * grime_amount * 0.4 * smoothstep(0.4, 0.8, n);
	g = clamp(g, 0.0, 0.85);
	ALBEDO = mix(col, grime_color, g);
	ROUGHNESS = mix(mix(rough, 0.28, low * wet_base * wall), 0.18, glass);
	METALLIC = metal;
	if (window_mode != 0) {
		// Lit in soft patches a few windows wide (mode 1), or pane by pane (mode 2).
		float lit;
		float pick;
		if (!drawn) {
			lit = smoothstep(0.92 - window_lit, 1.0 - window_lit, vnoise(wc * vec2(0.9, 1.3) + vec2(5.3, 1.7)));
			pick = vnoise(wc * 0.37 + vec2(17.0, 3.0));
		} else {
			vec2 cell = floor(wc / window_size);
			lit = step(1.0 - window_lit, hash21(cell + vec2(7.0, 3.0)));
			pick = hash21(cell + vec2(1.0, 19.0));
		}
		vec3 wcol = mix(window_warm, window_cool, step(0.62, pick));
		EMISSION = wcol * window_glow * glass * lit * pane * (1.0 - g * 0.5);
		ALBEDO = mix(ALBEDO, ALBEDO * 0.45, glass * (1.0 - lit));
	}
#ifdef FADE
	ALPHA = fade_alpha;
#endif
}
