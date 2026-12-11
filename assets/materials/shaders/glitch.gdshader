shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// Cyberdeck status (M3-7): horizontal glitch bands laid over an enemy's body as
// its material_overlay. Cyan while stunned or burning, green while turned.
// The band pattern re-rolls 12 times a second from a hash of the time; a few
// bands slide sideways by at most 0.06 units. motion 0 (reduced motion, or the
// wg_motion global at 0) holds the bands still and moves nothing: they stay,
// because they carry state. Presentation only: nothing here reaches the sim.

global uniform float wg_motion;

uniform vec4 tint : source_color = vec4(0.24, 0.91, 1.0, 1.0);
uniform float motion = 1.0;
uniform float strength : hint_range(0.0, 2.0) = 0.8;

float band_hash(float n) {
	return fract(sin(n * 91.3458) * 47453.5453);
}

// The re-roll step: frozen at 0 when motion is off.
float glitch_step() {
	return floor(TIME * 12.0) * clamp(motion * wg_motion, 0.0, 1.0);
}

void vertex() {
	float m = clamp(motion * wg_motion, 0.0, 1.0);
	vec3 vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = band_hash(floor(vp.y * 8.0) + glitch_step() * 7.13);
	float shift = h > 0.7 ? (h - 0.85) * 0.4 : 0.0;
	VERTEX.x += shift * m;
}

void fragment() {
	float h = band_hash(floor(VERTEX.y * 14.0) + glitch_step() * 7.13);
	float on = step(0.45, h);
	float scan = 0.5 + 0.5 * sin(VERTEX.y * 120.0);
	ALBEDO = tint.rgb;
	ALPHA = clamp(strength * (0.2 + 0.8 * on) * (0.55 + 0.45 * scan), 0.0, 1.0);
}
