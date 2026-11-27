shader_type spatial;
// Steep-street concrete with the ring-stamped anti-slip pattern (輪っか滑り止め) of Japanese hill roads.
// World-space rings on a staggered grid; the grooves fade out where they would shimmer.
uniform vec3 base : source_color = vec3(0.60, 0.59, 0.56);
uniform float pitch = 0.2;          // ring grid spacing (m)
uniform float radius = 0.065;       // ring radius (m)
uniform float wet = 0.0;

varying vec3 wpos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * vnoise(p); p *= 2.1; a *= 0.5; } return s; }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 uv = wpos.xz;
	vec2 g = uv / pitch;
	g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 c = (fract(g) - 0.5) * pitch;
	float r = length(c);
	float fw = fwidth(r) * 1.5 + 1e-4;
	float groove = 1.0 - smoothstep(0.006, 0.006 + fw, abs(r - radius));
	groove *= 1.0 - smoothstep(0.004, 0.012, fwidth(uv.x));
	float blot = fbm(uv * 0.35);
	float fine = vnoise(uv * 9.0);
	vec3 col = base * (0.84 + 0.24 * blot) * (0.94 + 0.1 * fine);
	// tyre-polished centre of each lane, darker grime in the grooves
	col *= 1.0 - groove * 0.32;
	col *= 1.0 - 0.18 * smoothstep(0.55, 0.85, fbm(uv * 0.7));
	ALBEDO = col * mix(1.0, 0.68, wet);
	ROUGHNESS = mix(0.9, 0.35, wet) * (0.9 + 0.1 * fine);
	SPECULAR = 0.35;
}
