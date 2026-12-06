shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Wet ground for flat, upward-facing planes: streets, the plaza, the canal.
// A world-space puddle mask lowers roughness, rain rings disturb the normal
// inside puddles, and a streaked tint of the zone's lamp colour stands in for
// reflections ("fake" reflections: no screen-space pass, Deck-safe).

#include "res://assets/materials/shaders/noise.gdshaderinc"

global uniform float wg_motion;  // 1 normal, 0 reduced motion
global uniform float wg_wet;  // 0 dry .. 1 raining

uniform vec3 base_color : source_color = vec3(0.09, 0.1, 0.13);
uniform vec3 reflect_color : source_color = vec3(0.56, 0.91, 1.0);
uniform float reflect_strength = 0.1;
uniform float puddle_amount : hint_range(0.0, 1.0) = 0.45;
uniform float puddle_scale = 0.21;
uniform float rough_dry : hint_range(0.0, 1.0) = 0.5;
uniform float rough_wet : hint_range(0.0, 1.0) = 0.06;
uniform float metal_wet : hint_range(0.0, 1.0) = 0.45;
uniform float ripple_strength = 0.3;
uniform float ripple_scale = 1.3;
uniform vec2 pave_size = vec2(0.0);  // paving slabs in tiles (0 = poured asphalt)
uniform float pave_strength = 0.0;
uniform float crack_amount : hint_range(0.0, 1.0) = 0.0;  // cracks and tar repairs
uniform float swell_strength = 0.0;  // open water: slow waves on top of the rings
uniform vec2 streak_dir = vec2(0.7071, 0.7071);  // ground direction away from the camera

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// One expanding ring per cell; the ring never leaves its cell.
vec2 ring(vec2 p, float t) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 h = hash22(cell);
	vec2 c = 0.32 + 0.36 * h;
	float period = 1.1 + h.x * 1.4;
	float ph = fract(t / period + h.y);
	vec2 d = f - c;
	float r = length(d);
	float radius = ph * 0.3;
	float w = sin((r - radius) * 70.0) * smoothstep(0.045, 0.0, abs(r - radius)) * (1.0 - ph);
	return (r > 0.0001 ? d / r : vec2(0.0)) * w;
}

void fragment() {
	vec2 xz = wpos.xz;
	float wet = clamp(wg_wet, 0.0, 1.0);
	float n = fbm2(xz * puddle_scale);
	float th = mix(0.98, 0.0, puddle_amount * wet);
	float m = smoothstep(th - 0.09, th + 0.09, n);
	float grain = vnoise(xz * 5.0);
	float blot = vnoise(xz * 0.6 + vec2(41.0, 17.0));

	vec3 dry = base_color * (0.82 + 0.28 * grain) * (0.85 + 0.3 * blot);
	if (pave_size.x > 0.0) {
		// Slabs: a joint between them and a tone per slab.
		vec2 pf = fract(xz / pave_size);
		vec2 pe = min(pf, 1.0 - pf) * pave_size;
		float joint = smoothstep(0.0, 0.05, min(pe.x, pe.y));
		float tone = 0.86 + 0.28 * hash21(floor(xz / pave_size));
		dry *= mix(1.0, mix(0.5, tone, joint), pave_strength);
	}
	if (crack_amount > 0.0) {
		// Cracks follow the mid-line of a slow noise; tar repairs are darker, smoother blots.
		float cn = fbm2(xz * 0.55 + vec2(7.3, 2.9));
		float crack = smoothstep(0.022, 0.0, abs(cn - 0.5)) * smoothstep(0.35, 0.6, vnoise(xz * 0.21 + vec2(3.0, 8.0)));
		float tar = smoothstep(0.7, 0.76, fbm2(xz * 0.33 + vec2(31.0, 12.0)));
		dry *= 1.0 - crack_amount * (0.55 * crack + 0.3 * tar);
	}
	ALBEDO = mix(dry, base_color * 0.6, m);
	ROUGHNESS = mix(rough_dry - 0.12 * wet * blot, rough_wet, m);
	METALLIC = mix(0.08, metal_wet, m);

	float t = TIME * wg_motion;
	vec2 g = ring(xz * ripple_scale, t) + ring(xz * ripple_scale * 1.9 + vec2(5.3, 2.1), t * 1.3) * 0.6;
	g *= ripple_strength * wet * wg_motion * m;
	if (swell_strength > 0.0) {
		vec2 s = vec2(vnoise(xz * 0.7 + vec2(t * 0.22, 0.0)), vnoise(xz * 0.7 + vec2(0.0, t * 0.18) + 9.0)) - 0.5;
		g += s * swell_strength;
	}
	vec3 wn = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);

	// Streaks: noise stretched along the view's ground direction, as lights smear on wet road.
	vec2 perp = vec2(-streak_dir.y, streak_dir.x);
	vec2 q = vec2(dot(xz, perp) * 0.9, dot(xz, streak_dir) * 0.11);
	float streak = smoothstep(0.42, 0.85, fbm2(q + g * 0.6));
	EMISSION = reflect_color * reflect_strength * m * streak;
}
