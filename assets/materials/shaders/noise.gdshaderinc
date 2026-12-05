// Value noise shared by the Wraith Gate shaders. Presentation only: nothing
// here can reach the simulation. No textures, so it is the same on every
// renderer and costs no memory.

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec2 hash22(vec2 p) {
	float n = hash21(p);
	return vec2(n, hash21(p + n * 37.0 + 11.7));
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Two octaves, 0..1.
float fbm2(vec2 p) {
	return vnoise(p) * 0.65 + vnoise(p * 2.7 + vec2(13.1, 7.9)) * 0.35;
}
