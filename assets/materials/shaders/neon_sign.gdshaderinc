// Body of the signage shader. A sign hums (a few percent), and one sign in
// four has a bad tube that stutters for a moment every several seconds. The
// phase comes from where the sign stands, so every sign differs and none needs
// its own parameter. Reduced motion (wg_motion 0) holds every sign steady.

global uniform float wg_motion;

uniform vec4 color : source_color = vec4(0.24, 0.91, 1.0, 1.0);
uniform float energy = 2.2;
uniform float flicker : hint_range(0.0, 1.0) = 1.0;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float unrest : hint_range(0.0, 1.0) = 0.0;   // M3-15: a frightened zone's signs stutter more

varying float phase;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	phase = fract(sin(dot(floor(o.xz * 2.0), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float t = TIME;
	float hum = 0.95 + 0.05 * sin(t * (16.0 + phase * 9.0) + phase * 40.0);
	float faulty = step(0.75 - 0.5 * unrest, phase);                              // 1 sign in 4 -> 3 in 4
	float window = step(0.86 - 0.3 * unrest, fract(t * 0.11 + phase * 7.0));      // 14% of the time -> 44%
	float slot = floor(t * 9.0 + phase * 91.0);
	float r = fract(sin(slot * 91.7 + phase * 311.0) * 43758.5453);
	float drop = faulty * window * step(0.45, r);
	float k = mix(1.0, hum * (1.0 - 0.55 * drop), flicker * wg_motion);
	ALBEDO = color.rgb;
	EMISSION = color.rgb * energy * k;
	ROUGHNESS = 0.6;
#ifdef FADE
	ALPHA = fade_alpha;
#endif
}
