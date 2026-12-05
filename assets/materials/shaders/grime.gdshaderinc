// Body of the building shader. grime.gdshader is opaque; grime_fade.gdshader
// defines FADE and writes ALPHA (the camera's occlusion fade). Keeps the kit
// atlas as albedo times a tint, then adds dirt in world space (triplanar, so
// scaled and stretched kit pieces all get the same grain): soot that pools
// toward the street, streaks down the walls and stains on roofs.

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

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 col = texture(albedo_tex, UV).rgb * tint.rgb;
	vec3 an = abs(wnrm);
	an /= (an.x + an.y + an.z + 0.0001);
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
	ROUGHNESS = mix(rough, 0.28, low * wet_base * wall);
	METALLIC = metal;
#ifdef FADE
	ALPHA = fade_alpha;
#endif
}
