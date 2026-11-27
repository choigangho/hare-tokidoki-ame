shader_type spatial;
// Ground: grass on flats, dirt where worn/steep, rock on cliffs, snow on top in winter.
uniform float snow = 0.0;
uniform float wet = 0.0;
uniform vec3 grass_a : source_color = vec3(0.30, 0.38, 0.18);
uniform vec3 grass_b : source_color = vec3(0.42, 0.44, 0.22);
uniform vec3 dirt : source_color = vec3(0.40, 0.33, 0.25);
uniform vec3 rock : source_color = vec3(0.42, 0.41, 0.39);

varying vec3 wpos;
varying float slope_v;
varying float forest_v;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 5; i++) { s += a * vnoise(p); p *= 2.03; a *= 0.5; } return s; }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	slope_v = COLOR.r;
	forest_v = COLOR.g;
}

void fragment() {
	vec2 p = wpos.xz;
	float large = fbm(p * 0.012);
	float mid = fbm(p * 0.11);
	float fine = vnoise(p * 3.0);
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	float detail = 1.0 - smoothstep(20.0, 120.0, dist);   // fade high-frequency variation with distance (no moire)
	vec3 g = mix(grass_a, grass_b, smoothstep(0.25, 0.75, large));
	g *= 0.94 + 0.12 * mid;
	g *= 1.0 + (fine - 0.5) * 0.10 * detail;
	float dirt_m = smoothstep(0.35, 0.65, slope_v + (mid - 0.5) * 0.5) ;
	dirt_m = max(dirt_m, smoothstep(0.62, 0.7, fbm(p * 0.07)) * 0.8);
	vec3 col = mix(g, dirt * (0.85 + 0.3 * mid), dirt_m);
	// forest floor: needles, leaf litter, shade
	vec3 floor_c = mix(vec3(0.17, 0.15, 0.11), vec3(0.14, 0.17, 0.10), mid) * (0.85 + 0.3 * fine);
	col = mix(col, floor_c, smoothstep(0.3, 0.7, forest_v));
	float rock_m = smoothstep(0.6, 0.85, slope_v + (fine - 0.5) * 0.2);
	col = mix(col, rock * (0.7 + 0.5 * mid), rock_m);
	float snow_m = snow * smoothstep(0.75, 0.4, slope_v) * (0.8 + 0.2 * mid);
	col = mix(col, vec3(0.92, 0.94, 0.97), snow_m);
	ALBEDO = col * mix(1.0, 0.62, wet * (1.0 - snow_m));
	ROUGHNESS = mix(mix(0.95, 0.88, rock_m), 0.45, wet * 0.7) * (1.0 - snow_m * 0.3);
	SPECULAR = 0.3;
	// fake small-scale normal detail
	float e = 0.05;
	float hx = vnoise((p + vec2(e, 0)) * 2.0) - vnoise((p - vec2(e, 0)) * 2.0);
	float hz = vnoise((p + vec2(0, e)) * 2.0) - vnoise((p - vec2(0, e)) * 2.0);
	NORMAL_MAP = normalize(vec3(-hx * 1.2, -hz * 1.2, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.35 * detail;
}
