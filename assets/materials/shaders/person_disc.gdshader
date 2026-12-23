shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A soft pool of light on the ground under a person (M4-20): full from the
// centre to 0.3 of the radius (mostly under the feet), gone at the rim of the quad. Alpha-mixed, not additive, and under the
// glow threshold, so it cannot bloom. It never moves.

uniform vec4 disc_color : source_color = vec4(1.0, 0.9, 0.78, 1.0);
uniform float disc_energy : hint_range(0.0, 0.8) = 0.6;
uniform float disc_alpha : hint_range(0.0, 1.0) = 0.3;

void fragment() {
	float d = clamp(length(UV * 2.0 - 1.0), 0.0, 1.0);
	float fall = 1.0 - smoothstep(0.3, 1.0, d);
	ALBEDO = disc_color.rgb * disc_energy;
	ALPHA = disc_alpha * fall;
}
