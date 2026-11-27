shader_type spatial;
// Weathered concrete / painted surfaces in world space: blotches, vertical rain streaks below edges,
// formwork lines, splash dirt near the ground. Works on any mesh without UVs.
uniform vec3 base : source_color = vec3(0.60, 0.59, 0.56);
uniform float streaks = 1.0;        // rain-streak strength
uniform float formwork = 0.6;       // horizontal panel lines every `panel` metres
uniform float panel = 0.9;
uniform float grime = 1.0;
uniform float wet = 0.0;
uniform float rough = 0.9;
uniform float ground_y = 0.0;       // splash band reference

varying vec3 wpos;
varying vec3 wnrm;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * vnoise(p); p *= 2.1; a *= 0.5; } return s; }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 an = abs(wnrm);
	// planar coords: walls use (horizontal, y), floors use xz
	vec2 uv = an.y > 0.7 ? wpos.xz : vec2(an.x > an.z ? wpos.z : wpos.x, wpos.y);
	float blot = fbm(uv * 0.35);
	float fine = vnoise(uv * 7.0);
	vec3 col = base * (0.86 + 0.22 * blot) * (0.95 + 0.1 * fine);
	float dirt = 0.0;
	if (an.y < 0.7) {
		// streaks: thin vertical bands with random length, stronger near the top of each panel
		float h = uv.x * 3.1;
		float band = vnoise(vec2(h, 0.0)) * vnoise(vec2(h * 2.7, 5.0));
		float len = vnoise(vec2(h * 0.7, uv.y * 0.15));
		dirt += streaks * smoothstep(0.25, 0.6, band) * smoothstep(0.3, 0.9, len) * 0.35;
		// formwork joints
		float j = abs(fract(uv.y / panel) - 0.5);
		col *= 1.0 - formwork * 0.08 * smoothstep(0.47, 0.5, j);
		// ground splash
		dirt += grime * 0.35 * (1.0 - smoothstep(0.0, 1.2, wpos.y - ground_y)) * (0.6 + 0.4 * blot);
	} else {
		dirt += grime * 0.2 * smoothstep(0.55, 0.8, fbm(uv * 0.8));
	}
	col *= 1.0 - clamp(dirt, 0.0, 0.6);
	ALBEDO = col * mix(1.0, 0.7, wet);
	ROUGHNESS = mix(rough, 0.35, wet) * (0.9 + 0.1 * fine);
	SPECULAR = 0.35;
}
